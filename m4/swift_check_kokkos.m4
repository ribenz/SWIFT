# SPDX-License-Identifier: LGPL-3.0-or-later
# Configure the optional Kokkos target and check the installed backend.
AC_DEFUN([SWIFT_CHECK_KOKKOS], [
have_kokkos="no"
AS_IF([test "x$with_kokkos" != "xno"], [
  AS_CASE([$with_kokkos], [/*], [],
    [AC_MSG_ERROR([--with-kokkos requires an absolute installation prefix])])
  AS_CASE([$with_kokkos_backend], [serial|cuda], [],
    [AC_MSG_ERROR([supported Kokkos backends are serial and cuda])])
  KOKKOS_CPPFLAGS="-I$with_kokkos/include $KOKKOS_CPPFLAGS"
  AS_IF([test -f "$with_kokkos/lib64/libkokkoscore.a" || test -f "$with_kokkos/lib64/libkokkoscore.so"],
    [kokkos_libdir="$with_kokkos/lib64"], [kokkos_libdir="$with_kokkos/lib"])
  KOKKOS_LDFLAGS="-L$kokkos_libdir -Wl,-rpath,$kokkos_libdir $KOKKOS_LDFLAGS"
  AS_IF([test -z "$KOKKOS_LIBS"], [
    KOKKOS_LIBS="-lkokkoscore -ldl -lpthread"
    AS_IF([test "x$with_kokkos_backend" = "xcuda"], [KOKKOS_LIBS="$KOKKOS_LIBS -lcuda"])
  ])
  AS_IF([test "x$with_kokkos_backend" = "xcuda"], [
    AS_CASE([$with_kokkos_cuda_arch], [""|yes|no],
      [AC_MSG_ERROR([expected --with-kokkos-cuda-arch=ARCH (e.g. native or sm_80)])])
    KOKKOS_CXXFLAGS="-std=c++20 --extended-lambda --expt-relaxed-constexpr -arch=$with_kokkos_cuda_arch $KOKKOS_CXXFLAGS"
  ], [KOKKOS_CXXFLAGS="-std=c++20 $KOKKOS_CXXFLAGS"])
  swift_kokkos_save_CPPFLAGS="$CPPFLAGS"
  swift_kokkos_save_CXXFLAGS="$CXXFLAGS"
  swift_kokkos_save_LDFLAGS="$LDFLAGS"
  swift_kokkos_save_LIBS="$LIBS"
  CPPFLAGS="$CPPFLAGS $KOKKOS_CPPFLAGS"
  CXXFLAGS="$CXXFLAGS $KOKKOS_CXXFLAGS"
  LDFLAGS="$LDFLAGS $KOKKOS_LDFLAGS"
  LIBS="$KOKKOS_LIBS $LIBS"
  AC_LANG_PUSH([C++])
  AC_MSG_CHECKING([whether Kokkos matches the selected backend])
  AS_IF([test "x$with_kokkos_backend" = "xcuda"], [
    AC_COMPILE_IFELSE([AC_LANG_PROGRAM([[
#include <Kokkos_Core.hpp>
#include <type_traits>
#ifndef KOKKOS_ENABLE_CUDA
#error Kokkos was not built with CUDA
#endif
static_assert(std::is_same_v<Kokkos::DefaultExecutionSpace, Kokkos::Cuda>);
]], [[]])], [], [
      AC_MSG_FAILURE([cannot compile Kokkos CUDA for $with_kokkos_cuda_arch.
Check CXX (nvcc_wrapper) and set --with-kokkos-cuda-arch=ARCH if no GPU is visible.])
    ])
  ], [
    AC_COMPILE_IFELSE([AC_LANG_PROGRAM([[
#include <Kokkos_Core.hpp>
#include <type_traits>
#ifndef KOKKOS_ENABLE_SERIAL
#error Kokkos was not built with Serial
#endif
static_assert(std::is_same_v<Kokkos::DefaultExecutionSpace, Kokkos::Serial>);
]], [[]])], [], [AC_MSG_FAILURE([Serial Kokkos headers/compiler mismatch; inspect config.log])])
  ])
  AC_MSG_RESULT([yes])
  # This probe only links. The test suite verifies execution and results.
  AC_MSG_CHECKING([whether CXX can compile and link a Kokkos kernel])
  AC_LINK_IFELSE([AC_LANG_PROGRAM([[#include <Kokkos_Core.hpp>]], [[
Kokkos::initialize();
int sum = 0;
Kokkos::parallel_reduce("configure_check", 4,
    KOKKOS_LAMBDA(const int i, int &value) { value += i; }, sum);
Kokkos::finalize();
]])], [AC_MSG_RESULT([yes])],
    [AC_MSG_FAILURE([cannot compile/link Kokkos; check CXX, KOKKOS_* flags and config.log])])
  AC_LANG_POP([C++])
  CPPFLAGS="$swift_kokkos_save_CPPFLAGS"
  CXXFLAGS="$swift_kokkos_save_CXXFLAGS"
  LDFLAGS="$swift_kokkos_save_LDFLAGS"
  LIBS="$swift_kokkos_save_LIBS"
  have_kokkos="yes"
])
AC_SUBST([KOKKOS_CPPFLAGS])
AC_SUBST([KOKKOS_CXXFLAGS])
AC_SUBST([KOKKOS_LDFLAGS])
AC_SUBST([KOKKOS_LIBS])
AM_CONDITIONAL([HAVEKOKKOS], [test "x$have_kokkos" = "xyes"])
])
