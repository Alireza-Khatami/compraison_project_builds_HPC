// Headless driver for MATFP: the same calls, in the same order, as the GuiWindow buttons
// Stage1..Stage4, Thinning and "save MAT .ma"/".ply". Display-only calls (show_*) are left out.
// MATFP's own sources are not modified: the private GuiWindow members are reached with
// `#define private public` around its header, and the driver links the unmodified libmatfp.a.
#include <geogram/basic/command_line.h>
#include <geogram/basic/command_line_args.h>
#include <igl/Timer.h>
#include <matfp/Common.h>
#include <matfp/Logger.h>
#include <matfp/ThreeDimensionalShape.h>
#include <matfp/Args.h>

#include <CLI/CLI.hpp>
#include <string>
#include <unistd.h>

#include "matfp/AABBWrapper.h"
#include "matfp/FeaturePreservation.h"
#include "matfp/InternalFeatureAddition.h"
#include "matfp/IterateSpheres.h"
#include "matfp/LFS.h"
#include "matfp/MedialMeshGenerator.h"
#include "matfp/MedialSpheresProcessor.h"
#include "matfp/MeshIO.h"
#include "matfp/MeshProcessor.h"
#include "matfp/NonManifoldMesh/Nonmanifoldmesh.h"
#include "matfp/RPDGenerator.h"
#include "matfp/ShrinkSpheres.h"
#include "matfp/Thinning.h"
#include "matfp/Triangulation.h"
#include "matfp/Types/CommonTypes.h"
#include "matfp/Types/OtherTypes.h"
#include "matfp/UpdateSpheres.h"
#include "matfp/WindingFilter.h"

#define private public
#include "matfp/GuiWindow.h"
#undef private

using namespace matfp;

int main(int argc, char* argv[]) {
  int log_level = 1;
  std::string log_filename;
  double thinning = 0.3;  // GUI default of the "threshold" field
  bool save_ply = false;
  bool no_thinning = false;
  Args args;

  CLI::App app{"matfp_cli"};
  app.add_option("input,--input", args.input_surface_path, ".geogram from MATFP_PRE")->required();
  app.add_option("--ds", args.downsample_percentage, "as MATFP --ds");
  app.add_option("--r", args.rsample, "as MATFP --r");
  app.add_option("--cc", args.cc_len_eps, "as MATFP --cc");
  app.add_option("--thinning", thinning, "GUI 'threshold' next to the Thinning button (default 0.3)");
  app.add_flag("--no-thinning", no_thinning, "skip the Thinning button");
  app.add_flag("--save-ply", save_ply, "also press 'save MAT .ply'");
  app.add_option("--level", log_level, "Log level (0 = most verbose, 6 = off).");
  try {
    app.parse(argc, argv);
  } catch (const CLI::ParseError& e) {
    return app.exit(e);
  }
  matfp::Logger::init("matfp", true, log_filename);
  log_level = std::max(0, std::min(6, log_level));
  spdlog::set_level(static_cast<spdlog::level::level_enum>(log_level));
  spdlog::flush_every(std::chrono::seconds(3));
  GEO::initialize();
  GEO::CmdLine::import_arg_group("algo");

  GuiWindow gui(args);
  if (gui.m_shape3D == nullptr || gui.m_shape3D->sf_mesh.vertices.nb() == 0) {
    fprintf(stderr, "could not load %s\n", args.input_surface_path.c_str());
    return 2;
  }
  auto* s = gui.m_shape3D;
  igl::Timer timer;
  timer.start();

  // Stage1
  matfp::generate_lfs(*s, false);
  matfp::mesh_remesh_split_sharp_edges(*s, false);
  matfp::update_dt(*s, false);
  matfp::prepare_all_medial_spheres(*s, false);
  matfp::insert_spheres_for_concave_lines(s->tan_cc_lines, s->all_medial_spheres,
                                          args.cc_len_eps, args.cc_normal_eps);
  logger().info("Stage1 took {}s", timer.getElapsedTimeInSec());

  // Stage2
  matfp::shrink_spheres(s->sf_mesh, s->aabb_wrapper, s->tan_cc_lines, s->all_medial_spheres, false);
  matfp::update_spheres(s->sf_mesh, s->ref_fs_pairs_not_cross, s->aabb_wrapper, s->all_medial_spheres, false);
  logger().info("Stage2 took {}s", timer.getElapsedTimeInSec());

  // Stage3
  matfp::add_or_delete_for_se(s->all_medial_spheres, s->se_spheres, s->se_kd_tree_idx_to_se_tag,
                              s->se_kd_tree, s->se_kd_points, true, s->params.is_using_dilated_radius, false);
  matfp::generate_RT_for_dual_PD(s->all_medial_spheres, s->valid_medial_spheres, s->seed_points,
                                 s->feature_points, s->params.bb_points, s->rt,
                                 s->params.is_using_dilated_radius, false);
  matfp::generate_RT_dual_info(s->sf_mesh_wrapper.VI, s->sf_mesh_wrapper.FI, s->sf_mesh, s->aabb_wrapper, s->rt, false);
  matfp::create_mat_from_RT(s->all_medial_spheres, s->valid_medial_spheres, s->rt, s->mesh_name,
                            s->mat_refined, s->params.is_using_dilated_radius, false);
  logger().info("Stage3 took {}s", timer.getElapsedTimeInSec());

  // Stage4
  for (int i = 0; i < 2; i++) {
    matfp::check_invalid_mat_edges(s->mat_refined, s->valid_medial_spheres, s->all_medial_spheres,
                                   s->mat_refined.invalid_mat_edges, true, false);
    matfp::insert_internal_feature_spheres(s->sf_mesh, s->ref_fs_pairs_not_cross, s->aabb_wrapper,
                                           s->mat_refined.invalid_mat_edges, s->valid_medial_spheres,
                                           s->all_medial_spheres, false);
    matfp::add_or_delete_for_se(s->all_medial_spheres, s->se_spheres, s->se_kd_tree_idx_to_se_tag,
                                s->se_kd_tree, s->se_kd_points, true, s->params.is_using_dilated_radius, false);
    matfp::generate_RT_for_dual_PD(s->all_medial_spheres, s->valid_medial_spheres, s->seed_points,
                                   s->feature_points, s->params.bb_points, s->rt,
                                   s->params.is_using_dilated_radius, false);
    matfp::generate_RT_dual_info(s->sf_mesh_wrapper.VI, s->sf_mesh_wrapper.FI, s->sf_mesh, s->aabb_wrapper, s->rt, false);
    matfp::create_mat_from_RT(s->all_medial_spheres, s->valid_medial_spheres, s->rt, s->mesh_name,
                              s->mat_refined, s->params.is_using_dilated_radius, false);
  }
  logger().info("Stage4 took {}s", timer.getElapsedTimeInSec());

  // Thinning
  if (!no_thinning) {
    gui.given_thinning_thres = thinning;
    matfp::prune(s->valid_medial_spheres, s->all_medial_spheres, s->mat_refined,
                 gui.given_thinning_thres, false, false);
    logger().info("Thinning took {}s", timer.getElapsedTimeInSec());
  }

  // save MAT .ma / .ply
  if (save_ply) MatIO::write_nmm_ply(s->mat_refined.mat_name, s->mat_refined);
  MatIO::export_ma_clean(s->mat_refined.mat_name, s->mat_refined);
  printf("DONE matfp_cli\n");
  // ~GuiWindow() does `delete args` on a stack Args (upstream bug, crashes at exit); results are already written.
  fflush(stdout);
  fflush(stderr);
  _exit(0);
}
