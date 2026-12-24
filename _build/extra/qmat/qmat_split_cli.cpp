// Two-stage variant of qmat_cli.cpp (generate the initial medial mesh / simplify a given one). Adds --generate-only and --ma; everything else is qmat_cli.cpp unchanged.
// Command-line driver for the official Q-MAT. Calls the same functions, in the same order, as the GUI
// "Load Model" (openmeshfile2 / importMA / computeMA / initialize) and "Simplify Medial Mesh" (simplifySlab)
// actions of medialaxissimplification3d.cpp. No method code is changed or re-implemented.
#include "ThreeDimensionalShape.h"
#include <ctime>
#include <algorithm>
#include <cmath>
#include <cstdlib>
#include <cstring>
#include <iostream>
#include <fstream>
#include <string>
#include <vector>

static void usage()
{
	std::cerr <<
	"usage: qmat_cli MESH.off [options]\n"
	"  --target N              simplify medial mesh down to N vertices (repeatable: successive Simplify steps,\n"
	"                          each followed by an export). Default: GUI default, min(10000, numVertices/2).\n"
	"  --k X                   'Set k value' (0..1, GUI rounds to 8 decimals). Default 0.00001.\n"
	"  --ma-if-missing M       compute|fail. GUI asks 'Generate .ma file?' (default Yes). Default compute.\n"
	"  --out-prefix P          simplified .ma is written to P___v_<V>___e_<E>___f_<F>.ma.\n"
	"                          Default (GUI behaviour): <MESH minus .off>.ma___v_..\n"
	"  --generate-only         stage 1: compute the initial medial mesh <MESH minus .off>.ma (always, overwrites) and stop\n"
	"  --ma FILE               stage 2: use this initial medial mesh (.ma) instead of <MESH minus .off>.ma; never computed\n"
	"  --determine-vertex-type 'Determine Vertex Type' action (in the .ui, on no menu/toolbar) before simplifying\n"
	"Settings of initialize() that are commented out in this GUI build (defaults = the values hardcoded there):\n"
	"  --preserve-boundary-method N   0 (default), 1, 2, 3\n"
	"  --hyperbolic-weight-type N     0..3, default 3\n"
	"  --boundary-compute-scale N     0 (default), 1, 2, 3\n"
	"  --compute-hausdorff            default off\n"
	"  --prevent-inversion            default off\n";
}

static void die(const std::string &m) { std::cerr << "qmat_cli: error: " << m << std::endl; std::exit(2); }

static double ms(long c) { return 1000.0 * c / CLOCKS_PER_SEC; }

int main(int argc, char **argv)
{
	std::string meshfile;
	double k = 0.00001;
	std::vector<long> targets;
	bool compute_if_missing = true;
	bool have_out = false;
	std::string out_prefix;
	bool det_vtype = false;
	bool generate_only = false;
	std::string ma_override;
	int pbm = 0, hwt = 3, bcs = 0;
	bool chaus = false, pinv = false;

	for (int i = 1; i < argc; i++)
	{
		std::string a = argv[i];
		auto need = [&](const char *n) -> std::string {
			if (i + 1 >= argc) die(std::string(n) + " needs a value");
			return argv[++i];
		};
		if (a == "--target") { long t = std::atol(need("--target").c_str()); if (t < 1) die("--target must be >= 1"); targets.push_back(t); }
		else if (a == "--k") { k = std::atof(need("--k").c_str()); }
		else if (a == "--ma-if-missing") { std::string v = need("--ma-if-missing"); if (v == "compute") compute_if_missing = true; else if (v == "fail") compute_if_missing = false; else die("--ma-if-missing: compute|fail"); }
		else if (a == "--out-prefix") { out_prefix = need("--out-prefix"); have_out = true; }
		else if (a == "--determine-vertex-type") det_vtype = true;
		else if (a == "--generate-only") generate_only = true;
		else if (a == "--ma") ma_override = need("--ma");
		else if (a == "--preserve-boundary-method") pbm = std::atoi(need(a.c_str()).c_str());
		else if (a == "--hyperbolic-weight-type") hwt = std::atoi(need(a.c_str()).c_str());
		else if (a == "--boundary-compute-scale") bcs = std::atoi(need(a.c_str()).c_str());
		else if (a == "--compute-hausdorff") chaus = true;
		else if (a == "--prevent-inversion") pinv = true;
		else if (a == "-h" || a == "--help") { usage(); return 0; }
		else if (a.compare(0, 2, "--") == 0) die("unknown option " + a);
		else if (meshfile.empty()) meshfile = a;
		else die("more than one mesh given");
	}
	if (meshfile.empty()) { usage(); return 2; }
	if (meshfile.size() < 5 || meshfile.compare(meshfile.size() - 4, 4, ".off") != 0) die("mesh must be a .off file");
	if (generate_only && !ma_override.empty()) die("--generate-only writes <MESH>.ma; it cannot be combined with --ma");
	if (k < 0.0 || k > 1.0) die("--k must be in [0,1]");
	k = std::floor(k * 1e8 + 0.5) / 1e8;   // QInputDialog::getDouble(..., decimals = 8)
	if (pbm < 0 || pbm > 3 || hwt < 0 || hwt > 3 || bcs < 0 || bcs > 3) die("option value out of range");

	// ---- openmeshfile2 ("Load Model") ----
	std::string prefix = meshfile.substr(0, meshfile.size() - 4);
	std::cout << "Loading file " << meshfile << std::endl;
	ThreeDimensionalShape *shape = new ThreeDimensionalShape;
	std::ifstream stream(meshfile.c_str());
	if (!stream) die("cannot open " + meshfile);
	stream >> shape->input;
	shape->input.computebb();
	shape->input.GenerateList();
	shape->input.GenerateRandomColor();
	shape->input.compute_normals();
	shape->input_nmm.meshname = meshfile;

	shape->slab_initial = false;

	// ---- importMA(prefix) ----
	std::string mafile = prefix + ".ma";
	if (!ma_override.empty()) mafile = ma_override;
	{
		std::ifstream t(mafile.c_str());
		if (generate_only || !t.good())
		{
			if (!ma_override.empty()) die(mafile + " (--ma) does not exist");
			if (!generate_only && !compute_if_missing) die(mafile + " is missing (--ma-if-missing fail)");
			// ---- computeMA() ----
			std::ifstream streampol(meshfile.c_str());
			Polyhedron pol;
			streampol >> pol;
			Mesh_domain *pdom = new Mesh_domain(pol);
			shape->input.domain = pdom;
			shape->input_nmm.domain = pdom;
			shape->input_nmm.pmesh = &(shape->input);
			shape->input.computedt();
			shape->input.markpoles();
			shape->ComputeInputNMM();   // exports <prefix>.ma
			std::cout << "Done." << std::endl;
			std::ifstream t2(mafile.c_str());
			if (!t2.good()) die("medial axis computation did not produce " + mafile);
		}
	}
	if (generate_only) { std::cout << "Initial medial mesh written: " << mafile << std::endl; return 0; }
	std::cout << "Loading file " << mafile << std::endl;
	shape->input_nmm.meshname = mafile;
	shape->input_nmm.domain = shape->input.domain;
	shape->input_nmm.pmesh = &(shape->input);
	shape->slab_mesh.pmesh = &(shape->input);
	shape->slab_mesh.type = 1;
	shape->slab_mesh.bound_weight = 1.0;
	shape->LoadInputNMM(mafile);
	std::cout << "Done." << std::endl;

	// ---- rest of openmeshfile2: k, initialize(), LoadSlabMesh() ----
	shape->slab_mesh.k = k;
	shape->slab_mesh.preserve_boundary_method = pbm;
	shape->slab_mesh.hyperbolic_weight_type = hwt;
	shape->slab_mesh.compute_hausdorff = chaus;
	shape->slab_mesh.boundary_compute_scale = bcs;
	shape->slab_mesh.prevent_inversion = pinv;
	long ti = shape->LoadSlabMesh();
	std::cout << "Initial Time " << ms(ti) << " ms" << std::endl;
	SlabMesh *slab = &(shape->slab_mesh);
	std::cout << "medial mesh: " << slab->numVertices << " vertices, " << slab->numEdges << " edges, " << slab->numFaces << " faces" << std::endl;

	// ---- determineVertexType() (optional) ----
	if (det_vtype)
	{
		slab->DistinguishVertexType();
		slab->initBoundaryCollapseQueue();
	}

	// ---- simplifySlab() for each target ----
	bool default_target = targets.empty();
	if (default_target) targets.push_back(0);
	for (size_t i = 0; i < targets.size(); i++)
	{
		slab->CleanIsolatedVertices();
		long simplifyNum = default_target ? std::min(10000, (int)(slab->numVertices / 2)) : targets[i];
		if (simplifyNum < 1 || simplifyNum > (long)slab->numVertices)
			die("--target " + std::to_string(simplifyNum) + " outside the GUI range 1.." + std::to_string(slab->numVertices));

		long start_time = clock();
		slab->Simplify(slab->numVertices - simplifyNum);
		long end_time = clock();

		slab->ComputeFacesNormal();
		slab->ComputeVerticesNormal();
		slab->ComputeEdgesCone();
		slab->ComputeFacesSimpleTriangles();
		std::cout << "Simplify to " << simplifyNum << ": " << ms(end_time - start_time) << " ms, now "
			<< slab->numVertices << " vertices, " << slab->numEdges << " edges, " << slab->numFaces << " faces" << std::endl;

		// ---- exportSimplifiedMA() ----
		slab->Export(have_out ? out_prefix : shape->input_nmm.meshname);
	}
	return 0;
}
