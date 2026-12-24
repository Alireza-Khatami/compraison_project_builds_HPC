"""Adds the split-run flags to the headless driver of Structural MAT (src/main.cpp). Only main.cpp is edited, only in the driver:
new globals + flags (--stage all|generate|simplify, --state PATH), the state file writer/reader, and a gate in the headless main().
Without --stage the program runs exactly the original sequence. usage: python make_split_patch.py MAIN_CPP"""
import sys
p = sys.argv[1]; s = open(p, encoding="utf-8").read()

def rep(old, new):
    global s
    assert s.count(old) == 1, ("anchor not unique/found", old[:60], s.count(old))
    s = s.replace(old, new)

# 1. globals (next to g_initial_export_path)
rep("static std::string g_initial_export_path;\n",
    "static std::string g_initial_export_path;\n"
    "// Split run: --stage all (default, the original program) | generate (up to the 3D Voronoi, writes --state) | simplify (reads --state).\n"
    "static std::string g_stage = \"all\";\nstatic std::string g_state_path;\nstatic bool g_generation_flag_given = false;\n")

# 2. command line
rep('\t\t} else if (arg == "--export-initial") {',
    '\t\t} else if (arg == "--stage") {\n'
    '\t\t\tif (!nextArg(argc, argv, i, "--stage", g_stage)) return ParseResult::ExitFailure;\n'
    '\t\t\tif (g_stage != "all" && g_stage != "generate" && g_stage != "simplify") {\n'
    '\t\t\t\tstd::cerr << "Error: --stage must be all, generate or simplify." << std::endl; return ParseResult::ExitFailure;\n\t\t\t}\n'
    '\t\t} else if (arg == "--state") {\n'
    '\t\t\tif (!nextArg(argc, argv, i, "--state", g_state_path)) return ParseResult::ExitFailure;\n'
    '\t\t} else if (arg == "--export-initial") {')
for flag in ['"--samples"', '"--blue-noise"', '"--no-blue-noise"', '"--cad"', '"--organic"', '"--sigma"']:
    old = "\t\t} else if (arg == %s) {\n" % flag
    rep(old, old + "\t\t\tg_generation_flag_given = true;\n")

# 3. state file + gate, before the headless main
rep("int main(int argc, char** argv) {\n\tstd::string input_path;\n\tstd::string output_path;\n\n\tswitch (parseCommandLine(argc, argv, input_path, output_path)) {\n\t\tcase ParseResult::ExitSuccess: return 0;\n\t\tcase ParseResult::ExitFailure: return 1;\n\t\tcase ParseResult::Ok: break;\n\t}\n\n\tif (input_path.empty()) {",
r'''// ===================================================================================
// Split run. The state file holds everything runInitQueue() reads from the generate stage:
// the initial MAT (voronoi_res), the surface Voronoi regions, the samples and the per-site feature flags.
// Raw little-endian bytes (doubles, ints): the simplify stage starts from bit-identical data.
// ===================================================================================
#include <cstring>
#include <fstream>
#include <stdexcept>
namespace split_state {
static const char kMagic[8] = {'S','M','A','T','S','T','0','1'};
static const uint64_t kEnd = 0x454E44454E44ULL;
static uint64_t fnv1a(const void* p, size_t n, uint64_t h) {
	const unsigned char* b = static_cast<const unsigned char*>(p);
	for (size_t i = 0; i < n; ++i) { h ^= b[i]; h *= 1099511628211ULL; }
	return h;
}
static uint64_t inputHash() {
	uint64_t h = 1469598103934665603ULL;
	int64_t dims[4] = {input_mesh_V.rows(), input_mesh_V.cols(), input_mesh_F.rows(), input_mesh_F.cols()};
	h = fnv1a(dims, sizeof(dims), h);
	h = fnv1a(input_mesh_V.data(), sizeof(double) * input_mesh_V.size(), h);
	return fnv1a(input_mesh_F.data(), sizeof(int) * input_mesh_F.size(), h);
}
template <class T> static void put(std::ofstream& f, const T& x) { f.write(reinterpret_cast<const char*>(&x), sizeof(T)); }
template <class T> static void get(std::ifstream& f, T& x) { f.read(reinterpret_cast<char*>(&x), sizeof(T)); if (!f) throw std::runtime_error("state file truncated"); }
template <class M> static void putMat(std::ofstream& f, const M& m) {
	put<int64_t>(f, m.rows()); put<int64_t>(f, m.cols());
	f.write(reinterpret_cast<const char*>(m.data()), sizeof(typename M::Scalar) * m.size());
}
template <class M> static void getMat(std::ifstream& f, M& m) {
	int64_t r, c; get(f, r); get(f, c);
	if (r < 0 || c < 0 || r * c > (int64_t(1) << 33)) throw std::runtime_error("state file: bad matrix size");
	m.resize(r, c);
	f.read(reinterpret_cast<char*>(m.data()), sizeof(typename M::Scalar) * m.size());
	if (!f) throw std::runtime_error("state file truncated");
}
template <class V> static void putVec(std::ofstream& f, const V& v) {   // vector of fixed-size Eigen vectors
	put<uint64_t>(f, v.size());
	for (const auto& x : v) f.write(reinterpret_cast<const char*>(x.data()), sizeof(typename V::value_type));
}
template <class V> static void getVec(std::ifstream& f, V& v) {
	uint64_t n; get(f, n); if (n > (uint64_t(1) << 33)) throw std::runtime_error("state file: bad vector size");
	v.resize(n);
	for (auto& x : v) { f.read(reinterpret_cast<char*>(x.data()), sizeof(typename V::value_type)); if (!f) throw std::runtime_error("state file truncated"); }
}
static void write(const std::string& path) {
	std::ofstream f(path, std::ios::binary);
	if (!f) throw std::runtime_error("cannot open " + path + " for writing");
	f.write(kMagic, 8);
	put<uint64_t>(f, inputHash());
	put<int32_t>(f, samples_num); put<uint8_t>(f, using_blue_noise); put<uint8_t>(f, cad_input); put<float>(f, thres_hold_ours.sigma);
	put<uint8_t>(f, _boundry_feature_preserve);
	putMat(f, voronoi_res.vertices); putMat(f, voronoi_res.faces);
	put<uint64_t>(f, voronoi_res.face_sites.size());
	for (const auto& p : voronoi_res.face_sites) { put<int32_t>(f, p.first); put<int32_t>(f, p.second); }
	putVec(f, voronoi_res.vertex_sites);
	put<uint64_t>(f, voronoi_regions.size());
	for (const auto& a : voronoi_regions) {
		put<uint64_t>(f, a.size());
		for (const auto& b : a) putVec(f, b);
	}
	putVec(f, samples_sites);
	put<uint64_t>(f, sites_feature_crossing_flags.size());
	for (auto fl : sites_feature_crossing_flags) put<int32_t>(f, static_cast<int32_t>(fl));
	put<uint64_t>(f, kEnd);
	f.flush(); if (!f) throw std::runtime_error("write failed: " + path);
}
static void read(const std::string& path) {
	std::ifstream f(path, std::ios::binary);
	if (!f) throw std::runtime_error("cannot open state file " + path);
	char mg[8]; f.read(mg, 8);
	if (!f || std::memcmp(mg, kMagic, 8) != 0) throw std::runtime_error("not a Structural MAT state file: " + path);
	uint64_t h; get(f, h);
	if (h != inputHash()) throw std::runtime_error("state file was generated for a different input mesh (hash mismatch)");
	int32_t sn; uint8_t bn, cad, bfp; float sg;
	get(f, sn); get(f, bn); get(f, cad); get(f, sg); get(f, bfp);
	std::cout << "State: samples " << sn << ", blue noise " << int(bn) << ", " << (cad ? "cad" : "organic") << ", sigma " << sg
	          << ", boundary preserve (generate) " << int(bfp) << std::endl;
	getMat(f, voronoi_res.vertices); getMat(f, voronoi_res.faces);
	uint64_t nfs; get(f, nfs); voronoi_res.face_sites.resize(nfs);
	for (auto& p : voronoi_res.face_sites) { int32_t a, b; get(f, a); get(f, b); p = {a, b}; }
	getVec(f, voronoi_res.vertex_sites);
	uint64_t nr; get(f, nr); voronoi_regions.assign(nr, {});
	for (auto& a : voronoi_regions) { uint64_t nb; get(f, nb); a.assign(nb, {}); for (auto& b : a) getVec(f, b); }
	getVec(f, samples_sites);
	uint64_t nfl; get(f, nfl); sites_feature_crossing_flags.resize(nfl);
	for (auto& fl : sites_feature_crossing_flags) { int32_t v; get(f, v); fl = static_cast<FeatureType>(v); }
	uint64_t end; get(f, end);
	if (end != kEnd) throw std::runtime_error("state file: end marker missing");
	if (f.peek() != EOF) throw std::runtime_error("state file: trailing bytes");
}
}  // namespace split_state

int main(int argc, char** argv) {
	std::string input_path;
	std::string output_path;

	switch (parseCommandLine(argc, argv, input_path, output_path)) {
		case ParseResult::ExitSuccess: return 0;
		case ParseResult::ExitFailure: return 1;
		case ParseResult::Ok: break;
	}

	if (g_stage != "all" && g_state_path.empty()) {
		std::cerr << "Error: --stage " << g_stage << " needs --state <file>." << std::endl;
		return 1;
	}
	if (g_stage == "simplify" && g_generation_flag_given) {
		std::cerr << "Error: --samples/--blue-noise/--no-blue-noise/--cad/--organic/--sigma set the generate stage; the state file fixes them." << std::endl;
		return 1;
	}

	if (input_path.empty()) {''')

rep("\tapplyFeatureAngleThresholds();\n\trunDetectFeatureLines();\n\trunSampling();\n\trun2DVoronoi();\n\trun3DVoronoi();\n\trunInitQueue();\n\n\tif (!g_initial_export_path.empty()) {",
    "\ttry {\n"
    "\t\tif (g_stage == \"simplify\") {\n"
    "\t\t\tsplit_state::read(g_state_path);\n"
    "\t\t} else {\n"
    "\t\t\tapplyFeatureAngleThresholds();\n\t\t\trunDetectFeatureLines();\n\t\t\trunSampling();\n\t\t\trun2DVoronoi();\n\t\t\trun3DVoronoi();\n"
    "\t\t\tif (!g_state_path.empty()) { split_state::write(g_state_path); std::cout << \"State written: \" << g_state_path << std::endl; }\n"
    "\t\t}\n"
    "\t} catch (const std::exception& e) {\n\t\tstd::cerr << \"Error: \" << e.what() << std::endl;\n\t\treturn 1;\n\t}\n"
    "\tif (g_stage == \"generate\" && g_initial_export_path.empty()) return 0;\n"
    "\n\trunInitQueue();\n\n\tif (!g_initial_export_path.empty()) {")

rep("\t// Collapse until the target vertex count is met.",
    "\tif (g_stage == \"generate\") return 0;\n\n\t// Collapse until the target vertex count is met.")
open(p, "w", encoding="utf-8").write(s)
print("patched", p)
