// Command-line driver for VMAS. It builds the same objects as apps/vmas.cpp (App, mesh providers, the VMAS
// module), then calls the module's own functions in the order of the GUI actions. Nothing of the method is
// re-implemented. A (virtual) display is still needed because cgogn::ui::App creates a GL window on construction.
// The module keeps its parameters in private members; they are reached with `#define private public` for the
// single include of vmas.h (all its dependencies are included first, so nothing else is affected); `class` -> `struct`
// covers the members that sit before the first access label (the parameter struct and enums).
#include <cgogn/core/types/incidence_graph/incidence_graph.h>
#include <cgogn/core/types/maps/cmap/cmap2.h>
#include <cgogn/core/functions/attributes.h>
#include <cgogn/geometry/types/vector_traits.h>
#include <cgogn/geometry/functions/bounding_box.h>
#include <cgogn/io/surface/off.h>
#include <cgogn/ui/app.h>
#include <cgogn/ui/view.h>
#include <cgogn/core/ui_modules/mesh_provider.h>
#include <cgogn/geometry/algos/area.h>
#include <cgogn/geometry/algos/fitting.h>
#include <cgogn/geometry/algos/length.h>
#include <cgogn/geometry/algos/medial_axis.h>
#include <cgogn/geometry/functions/angle.h>
#include <cgogn/geometry/functions/distance.h>
#include <cgogn/geometry/types/spherical_quadric.h>
#include <Eigen/Sparse>
#include <libacc/bvh_tree.h>
#include <libacc/bvh_tree_spheres.h>
#include <libacc/kd_tree.h>
#include <GLFW/glfw3.h>
#include <boost/synapse/connect.hpp>
#include <set>
#include <mutex>
#include <thread>
#include <chrono>
#include <cstdio>
#include <cstdlib>
#include <fstream>
#include <iomanip>
#include <iostream>
#include <string>
#include <vector>

#define class struct
#define private public
#define protected public
#include <cgogn/geometry/ui_modules/vmas.h>
#undef class
#undef private
#undef protected

using namespace cgogn::numerics;

using Surface = cgogn::CMap2;
using Points = cgogn::CMap0;
using NonManifold = cgogn::IncidenceGraph;

template <typename T> using SAttribute = typename cgogn::mesh_traits<Surface>::Attribute<T>;
using SVertex = typename cgogn::mesh_traits<Surface>::Vertex;
using PVertex = typename cgogn::mesh_traits<Points>::Vertex;
using NMVertex = typename cgogn::mesh_traits<NonManifold>::Vertex;
using NMEdge = typename cgogn::mesh_traits<NonManifold>::Edge;
using NMFace = typename cgogn::mesh_traits<NonManifold>::Face;

using cgogn::geometry::Scalar;
using cgogn::geometry::Vec3;
using VMASModule = cgogn::ui::VMAS<Surface, Points, NonManifold>;

static void usage()
{
	std::cerr <<
	"usage: vmas_cli MESH.{off,obj,ply} --out PREFIX [options]     (needs a display, e.g. Xvfb with GLX)\n"
	"Parameters (GUI name in brackets; defaults = GUI defaults)\n"
	"  --init-nb-spheres N      [Init nb spheres] 1       --dilation F        [Init dilation factor, 1..4] 3\n"
	"  --auto-split 0|1         [Auto split] 1\n"
	"  --split-mode M           [Error threshold | Max nb sphere]: error|max-nb. default max-nb\n"
	"  --split-threshold F      [Threshold, 0..1] 0.00025        --max-nb-spheres N  [Nb spheres] 50\n"
	"  --point-cloud            [Point cloud mode] off\n"
	"  --lambda X               [Sync lambda on: update lambda = clustering lambda] 0.2\n"
	"  --update-lambda X  --clustering-lambda X    set one of them alone ([Sync lambda] off)\n"
	"  --sphere-correction 0|1  [Sphere correction step] 1     --correction-mode M  always|on-split. default always\n"
	"  --slow-down 0|1          [Slow down] 1                   --update-rate N      [Update rate, 1..1000] 1000\n"
	"  --auto-stop              [Auto stop] off\n"
	"  --noise F                [Noise factor, 0..0.1] 0.01 (used by the add-noise action)\n"
	"  --use-sqem-term 0|1      commented out in the GUI; default 1\n"
	"Actions, run in the order given (default: --do start)\n"
	"  --do init-spheres        [Init spheres] (uses --init-nb-spheres)\n"
	"  --do start               [Start spheres update]: loop update_spheres until --auto-stop fires or --max-iterations\n"
	"  --max-iterations N       [Stop spheres update] after N loop iterations (needed unless --auto-stop)\n"
	"  --do update              [Update spheres] one manual update (+ error)\n"
	"  --do clusters            [Compute clusters]\n"
	"  --do correct             [Correct spheres]\n"
	"  --do split-max-error     [Split max error sphere]\n"
	"  --do add-noise           [Add noise]            --do restore-position   [Restore position]\n"
	"  --do split-sphere=I      [key S on sphere I]    --do delete-sphere=I    [key D on sphere I]   (I = index in sphere order)\n"
	"Output\n"
	"  --out PREFIX             writes PREFIX.ma (v x y z r / e a b / f a b c) and prints iteration count, errors, timing\n"
	"  --frame original|normalized   coordinates of the .ma. VMAS rescales the input to [0,1]; default original\n"
	"Display-only GUI settings (error as colour, transparency, camera, mesh colours) have no effect on the result.\n";
}

static void die(const std::string &m) { std::cerr << "vmas_cli: error: " << m << std::endl; std::exit(2); }

int main(int argc, char **argv)
{
	std::string filename, out;
	std::vector<std::string> actions;
	bool origframe = true;
	long max_iter = -1;
	// parameters (only those given are applied)
	long init_nb = -1; double dilation = -1, thr = -1, lam = -1, ulam = -1, clam = -1, noise = -1;
	int auto_split = -1, corr = -1, slow = -1, sqem = -1, pcm = -1, astop = -1;
	long maxnb = -1, rate = -1;
	std::string smode, cmode;

	for (int i = 1; i < argc; i++)
	{
		std::string a = argv[i];
		auto need = [&]() -> std::string { if (i + 1 >= argc) die(a + " needs a value"); return argv[++i]; };
		if (a == "--out") out = need();
		else if (a == "--do") actions.push_back(need());
		else if (a == "--max-iterations") max_iter = std::atol(need().c_str());
		else if (a == "--init-nb-spheres") init_nb = std::atol(need().c_str());
		else if (a == "--dilation") dilation = std::atof(need().c_str());
		else if (a == "--auto-split") auto_split = std::atoi(need().c_str());
		else if (a == "--split-mode") smode = need();
		else if (a == "--split-threshold") thr = std::atof(need().c_str());
		else if (a == "--max-nb-spheres") maxnb = std::atol(need().c_str());
		else if (a == "--point-cloud") pcm = 1;
		else if (a == "--lambda") lam = std::atof(need().c_str());
		else if (a == "--update-lambda") ulam = std::atof(need().c_str());
		else if (a == "--clustering-lambda") clam = std::atof(need().c_str());
		else if (a == "--sphere-correction") corr = std::atoi(need().c_str());
		else if (a == "--correction-mode") cmode = need();
		else if (a == "--slow-down") slow = std::atoi(need().c_str());
		else if (a == "--update-rate") rate = std::atol(need().c_str());
		else if (a == "--auto-stop") astop = 1;
		else if (a == "--noise") noise = std::atof(need().c_str());
		else if (a == "--use-sqem-term") sqem = std::atoi(need().c_str());
		else if (a == "--frame") { std::string f = need(); if (f == "original") origframe = true; else if (f == "normalized") origframe = false; else die("--frame original|normalized"); }
		else if (a == "-h" || a == "--help") { usage(); return 0; }
		else if (a.compare(0, 2, "--") == 0) die("unknown option " + a);
		else if (filename.empty()) filename = a;
		else die("more than one mesh given");
	}
	if (filename.empty() || out.empty()) { usage(); return 2; }
	// GUI ranges
	if (init_nb == 0 || init_nb < -1) die("--init-nb-spheres must be >= 1");
	if (dilation != -1 && (dilation < 1.0 || dilation > 4.0)) die("--dilation must be in [1,4]");
	if (thr != -1 && (thr < 0.0 || thr > 1.0)) die("--split-threshold must be in [0,1]");
	for (double l : {lam, ulam, clam}) if (l != -1 && (l < 0.0 || l > 2.0)) die("lambda must be in [0,2]");
	if (noise != -1 && (noise < 0.0 || noise > 0.1)) die("--noise must be in [0,0.1]");
	if (rate != -1 && (rate < 1 || rate > 1000)) die("--update-rate must be in [1,1000]");
	if (!smode.empty() && smode != "error" && smode != "max-nb") die("--split-mode error|max-nb");
	if (!cmode.empty() && cmode != "always" && cmode != "on-split") die("--correction-mode always|on-split");
	if (lam != -1 && (ulam != -1 || clam != -1)) die("--lambda (synced) cannot be combined with --update-lambda/--clustering-lambda");
	if (actions.empty()) actions.push_back("start");

	// original-frame transform of the rescale done by load_surface_from_file (v' = (v - bbmin) / max_range)
	Vec3 bbmin(0, 0, 0); Scalar maxrange = 1.0;
	{
		Surface tmp;
		if (!cgogn::io::import_OFF(tmp, filename))
			die("cannot read " + filename + " (the original-frame output currently needs a .off input)");
		auto pos = cgogn::get_attribute<Vec3, SVertex>(tmp, "position");
		auto [mn, mx] = cgogn::geometry::bounding_box(*pos);
		bbmin = mn; Vec3 r = mx - mn; maxrange = std::max(r[0], std::max(r[1], r[2]));
	}

	// ---- vmas.cpp ----
	cgogn::thread_start();
	cgogn::ui::App app;
	app.set_window_title("VMAS");
	app.set_window_size(1000, 800);

	cgogn::ui::MeshProvider<Surface> mps(app);
	cgogn::ui::MeshProvider<Points> mpp(app);
	cgogn::ui::MeshProvider<NonManifold> mpnm(app);
	VMASModule sf(app);
	app.init_modules();

	cgogn::ui::View *v1 = app.current_view();
	v1->link_module(&mps);
	v1->link_module(&mpp);
	v1->link_module(&sf);

	Surface *s = mps.load_surface_from_file(filename);
	if (!s) die("file could not be loaded");

	auto s_vertex_position = cgogn::get_attribute<Vec3, SVertex>(*s, "position");
	mps.set_mesh_bb_vertex_position(*s, s_vertex_position);

	sf.set_selected_surface(*s);
	sf.set_surface_vertex_position(*s, s_vertex_position);
	sf.init_surface_data(*s);
	sf.init_spheres(*s, 1);

	// ---- parameters (the GUI widgets of left_panel) ----
	auto &p = sf.surface_parameters_[s];
	if (init_nb != -1) p.init_max_nb_spheres_ = (uint32)init_nb;
	if (dilation != -1) p.init_dilation_factor_ = (float32)dilation;
	if (auto_split != -1) p.auto_split_ = auto_split != 0;
	if (smode == "error") p.auto_split_mode_ = VMASModule::ERROR_THRESHOLD;
	if (smode == "max-nb") p.auto_split_mode_ = VMASModule::MAX_NB_SPHERES;
	if (thr != -1) p.auto_split_error_threshold_ = (float32)thr;
	if (maxnb != -1) p.auto_split_max_nb_spheres_ = (uint32)maxnb;
	if (pcm != -1) { p.point_cloud_mode_ = true; std::lock_guard<std::mutex> lock(p.mutex_); sf.compute_quadrics(p); }
	if (lam != -1) { p.sqem_update_lambda_ = (float32)lam; p.sqem_clustering_lambda_ = (float32)lam; }
	if (ulam != -1) p.sqem_update_lambda_ = (float32)ulam;
	if (clam != -1) p.sqem_clustering_lambda_ = (float32)clam;
	if (corr != -1) p.sphere_correction_ = corr != 0;
	if (cmode == "always") p.sphere_correction_mode_ = VMASModule::CORRECT_ALWAYS;
	if (cmode == "on-split") p.sphere_correction_mode_ = VMASModule::CORRECT_ON_SPLIT;
	if (slow != -1) p.slow_down_ = slow != 0;
	if (rate != -1) p.update_rate_ = (uint32)rate;
	if (astop != -1) p.auto_stop_ = true;
	if (noise != -1) p.noise_factor_ = (float32)noise;
	if (sqem != -1) p.use_sqem_term_ = sqem != 0;

	// ---- actions ----
	auto nth_sphere = [&](long idx) -> PVertex {
		PVertex res; long c = 0;
		cgogn::foreach_cell(*p.spheres_, [&](PVertex v) -> bool { if (c++ == idx) { res = v; return false; } return true; });
		if (!res.is_valid()) die("no sphere with index " + std::to_string(idx));
		return res;
	};
	for (const std::string &act : actions)
	{
		std::string name = act, arg;
		size_t eq = act.find('=');
		if (eq != std::string::npos) { name = act.substr(0, eq); arg = act.substr(eq + 1); }

		if (name == "init-spheres")
		{
			std::lock_guard<std::mutex> lock(p.mutex_);
			sf.init_spheres(*s, p.init_max_nb_spheres_);
		}
		else if (name == "start")
		{
			if (!p.auto_stop_ && max_iter < 1) die("--do start needs --auto-stop and/or --max-iterations N (the GUI loop runs until the Stop button)");
			// start_spheres_update(), run in this thread
			p.running_ = true;
			p.iteration_count_ = 0;
			p.total_error_diff_ = 0.0;
			p.last_total_error_ = std::numeric_limits<Scalar>::max();
			auto start = std::chrono::high_resolution_clock::now();
			while (true)
			{
				{
					std::lock_guard<std::mutex> lock(p.mutex_);
					sf.update_spheres(p);
					p.iteration_count_++;
				}
				if (p.slow_down_)
					std::this_thread::sleep_for(std::chrono::microseconds(1000000 / p.update_rate_));
				else
					std::this_thread::yield();

				if (p.auto_stop_)
				{
					if (p.total_error_diff_ < 1e-5)
					{
						switch (p.auto_split_mode_)
						{
						case VMASModule::ERROR_THRESHOLD:
							if (p.max_error_ < p.auto_split_error_threshold_) p.stopping_ = true;
							break;
						case VMASModule::MAX_NB_SPHERES:
							if (p.nb_spheres_ >= p.auto_split_max_nb_spheres_) p.stopping_ = true;
							break;
						}
					}
				}
				if (max_iter > 0 && (long)p.iteration_count_ >= max_iter) p.stopping_ = true;   // the Stop button
				if (p.stopping_) { p.stopping_ = false; p.running_ = false; break; }
			}
			auto end = std::chrono::high_resolution_clock::now();
			std::cout << "Sphere optimizations time: " << std::chrono::duration<Scalar>(end - start).count() << "s" << std::endl;
			std::cout << "Nb iterations: " << p.iteration_count_ << std::endl;
			std::lock_guard<std::mutex> lock(p.mutex_);
			sf.update_render_data(p);   // key U: rebuild the skeleton from the final state
		}
		else if (name == "update")
		{
			std::lock_guard<std::mutex> lock(p.mutex_);
			sf.update_spheres(p); sf.compute_spheres_error(p); sf.update_render_data(p);
		}
		else if (name == "clusters")
		{
			std::lock_guard<std::mutex> lock(p.mutex_);
			sf.compute_clusters(p); sf.compute_spheres_error(p); sf.update_render_data(p);
		}
		else if (name == "correct")
		{
			std::lock_guard<std::mutex> lock(p.mutex_);
			cgogn::parallel_foreach_cell(*p.spheres_, [&](PVertex v) -> bool { sf.correct_sphere(p, v); return true; });
			sf.compute_spheres_error(p); sf.update_render_data(p);
		}
		else if (name == "split-max-error")
		{
			std::lock_guard<std::mutex> lock(p.mutex_);
			sf.split_sphere(p, p.max_error_sphere_); sf.compute_clusters(p); sf.compute_spheres_error(p); sf.update_render_data(p);
		}
		else if (name == "add-noise")
		{
			std::lock_guard<std::mutex> lock(p.mutex_);
			sf.add_surface_noise(p);
		}
		else if (name == "restore-position")
		{
			std::lock_guard<std::mutex> lock(p.mutex_);
			sf.restore_surface_position(p);
		}
		else if (name == "split-sphere" || name == "delete-sphere")
		{
			if (arg.empty()) die(name + "=I needs a sphere index");
			PVertex sp = nth_sphere(std::atol(arg.c_str()));
			std::lock_guard<std::mutex> lock(p.mutex_);
			if (name == "split-sphere") sf.split_sphere(p, sp); else sf.remove_sphere(p, sp);
			sf.compute_clusters(p); sf.compute_spheres_error(p); sf.update_render_data(p);
		}
		else die("unknown action " + act);
	}

	// ---- export (no export exists in the GUI): spheres + skeleton edges/faces ----
	{
		std::lock_guard<std::mutex> lock(p.mutex_);
		sf.compute_skeleton(p);
	}
	std::vector<Scalar> radius;
	std::vector<Vec3> center;
	cgogn::foreach_cell(*p.spheres_, [&](PVertex v) -> bool {
		center.push_back(cgogn::value<Vec3>(*p.spheres_, p.spheres_position_, v));
		radius.push_back(cgogn::value<Scalar>(*p.spheres_, p.spheres_radius_, v));
		return true;
	});
	size_t nv = center.size();
	std::vector<std::pair<uint32, uint32>> E;
	std::vector<std::vector<uint32>> F;
	cgogn::foreach_cell(*p.skeleton_, [&](NMVertex v) -> bool { if (cgogn::index_of(*p.skeleton_, v) >= nv) die("skeleton/sphere index mismatch"); return true; });
	cgogn::foreach_cell(*p.skeleton_, [&](NMEdge e) -> bool {
		std::vector<uint32> vs;
		cgogn::foreach_incident_vertex(*p.skeleton_, e, [&](NMVertex v) -> bool { vs.push_back(cgogn::index_of(*p.skeleton_, v)); return true; });
		if (vs.size() != 2) die("skeleton edge without two vertices");
		E.push_back({vs[0], vs[1]});
		return true;
	});
	cgogn::foreach_cell(*p.skeleton_, [&](NMFace f) -> bool {
		std::vector<uint32> vs;
		cgogn::foreach_incident_vertex(*p.skeleton_, f, [&](NMVertex v) -> bool { vs.push_back(cgogn::index_of(*p.skeleton_, v)); return true; });
		F.push_back(vs);
		return true;
	});
	std::ofstream fo(out + ".ma");
	if (!fo) die("cannot write " + out + ".ma");
	fo << nv << " " << E.size() << " " << F.size() << "\n" << std::fixed << std::setprecision(15);
	for (size_t i = 0; i < nv; i++)
	{
		Vec3 c = center[i]; Scalar r = radius[i];
		if (origframe) { c = c * maxrange + bbmin; r = r * maxrange; }
		fo << "v " << c[0] << " " << c[1] << " " << c[2] << " " << r << "\n";
	}
	for (auto &e : E) fo << "e " << e.first << " " << e.second << "\n";
	for (auto &f : F) { fo << "f"; for (uint32 v : f) fo << " " << v; fo << "\n"; }
	std::cout << "spheres " << nv << ", skeleton edges " << E.size() << ", faces " << F.size()
		<< ", total error " << p.total_error_ << ", max error " << p.max_error_ << std::endl;
	std::cout << "wrote " << out << ".ma" << std::endl;
	return 0;
}
