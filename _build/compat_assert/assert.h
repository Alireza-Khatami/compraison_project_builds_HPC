/* glibc 2.28's assert.h is re-includable and emits extern "C" { on every re-include.
   MATTopo includes "thinning.h" (-> assert.h) inside a function body, which is legal on Ubuntu 20.04's glibc but not here.
   Make repeat includes a no-op. */
#ifndef NQMAT_ASSERT_SHIM_H
#define NQMAT_ASSERT_SHIM_H
#include_next <assert.h>
#endif
