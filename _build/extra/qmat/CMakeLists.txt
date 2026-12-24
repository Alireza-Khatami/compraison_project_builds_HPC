# Out-of-tree CMake for the official Q-MAT (Visual Studio/Qt) sources. Source files are used unmodified.
cmake_minimum_required(VERSION 3.16)
project(qmat_linux LANGUAGES CXX)
set(QSRC "" CACHE PATH "path to qmat_x64/qmat")
set(CMAKE_CXX_STANDARD 14)
set(CMAKE_AUTOMOC ON)
set(CMAKE_AUTOUIC ON)
set(CMAKE_AUTORCC ON)
find_package(Qt5 REQUIRED COMPONENTS Core Gui Widgets OpenGL)
find_package(CGAL REQUIRED)
find_package(OpenMP REQUIRED)
find_package(OpenGL REQUIRED)
set(SRCS ${QSRC}/main.cpp ${QSRC}/GLWidget.cpp ${QSRC}/Mesh.cpp ${QSRC}/PrimMesh.cpp ${QSRC}/SlabMesh.cpp
  ${QSRC}/ThreeDimensionalShape.cpp ${QSRC}/medialaxissimplification3d.cpp
  ${QSRC}/ColorRamp/ColorRamp.cpp ${QSRC}/GeometryObjects/GeometryObjects.cpp
  ${QSRC}/LinearAlgebra/Wm4Math.cpp ${QSRC}/LinearAlgebra/Wm4Matrix.cpp ${QSRC}/LinearAlgebra/Wm4Vector.cpp
  ${QSRC}/NonManifoldMesh/nonmanifoldmesh.cpp ${QSRC}/PsRender/PsRender.cpp
  ${QSRC}/medial_axis.ui ${QSRC}/medial_axis.qrc)
add_executable(qmat ${SRCS})
target_include_directories(qmat PRIVATE ${QSRC} ${QSRC}/ColorRamp ${QSRC}/GeometryObjects ${QSRC}/LinearAlgebra ${QSRC}/NonManifoldMesh ${QSRC}/PsRender ${COMPAT})
target_compile_options(qmat PRIVATE -fpermissive -w)
target_link_libraries(qmat PRIVATE Qt5::Core Qt5::Gui Qt5::Widgets Qt5::OpenGL CGAL::CGAL OpenMP::OpenMP_CXX OpenGL::GLU gmp mpfr)

# Command-line driver (calls the same code as the GUI actions; no GUI/GL widget sources).
add_executable(qmat_cli ${CMAKE_CURRENT_LIST_DIR}/qmat_cli.cpp ${QSRC}/Mesh.cpp ${QSRC}/PrimMesh.cpp ${QSRC}/SlabMesh.cpp
  ${QSRC}/ThreeDimensionalShape.cpp ${QSRC}/ColorRamp/ColorRamp.cpp ${QSRC}/GeometryObjects/GeometryObjects.cpp
  ${QSRC}/LinearAlgebra/Wm4Math.cpp ${QSRC}/LinearAlgebra/Wm4Matrix.cpp ${QSRC}/LinearAlgebra/Wm4Vector.cpp
  ${QSRC}/NonManifoldMesh/nonmanifoldmesh.cpp)
target_include_directories(qmat_cli PRIVATE ${QSRC} ${QSRC}/ColorRamp ${QSRC}/GeometryObjects ${QSRC}/LinearAlgebra ${QSRC}/NonManifoldMesh ${COMPAT})
target_compile_options(qmat_cli PRIVATE -fpermissive -w)
target_link_libraries(qmat_cli PRIVATE Qt5::Core Qt5::Gui Qt5::Widgets Qt5::OpenGL CGAL::CGAL OpenMP::OpenMP_CXX OpenGL::GLU gmp mpfr)

# Two-stage variant of the driver (--generate-only / --ma); qmat_cli above stays the reference.
add_executable(qmat_split_cli ${CMAKE_CURRENT_LIST_DIR}/qmat_split_cli.cpp ${QSRC}/Mesh.cpp ${QSRC}/PrimMesh.cpp ${QSRC}/SlabMesh.cpp
  ${QSRC}/ThreeDimensionalShape.cpp ${QSRC}/ColorRamp/ColorRamp.cpp ${QSRC}/GeometryObjects/GeometryObjects.cpp
  ${QSRC}/LinearAlgebra/Wm4Math.cpp ${QSRC}/LinearAlgebra/Wm4Matrix.cpp ${QSRC}/LinearAlgebra/Wm4Vector.cpp
  ${QSRC}/NonManifoldMesh/nonmanifoldmesh.cpp)
target_include_directories(qmat_split_cli PRIVATE ${QSRC} ${QSRC}/ColorRamp ${QSRC}/GeometryObjects ${QSRC}/LinearAlgebra ${QSRC}/NonManifoldMesh ${COMPAT})
target_compile_options(qmat_split_cli PRIVATE -fpermissive -w)
target_link_libraries(qmat_split_cli PRIVATE Qt5::Core Qt5::Gui Qt5::Widgets Qt5::OpenGL CGAL::CGAL OpenMP::OpenMP_CXX OpenGL::GLU gmp mpfr)
