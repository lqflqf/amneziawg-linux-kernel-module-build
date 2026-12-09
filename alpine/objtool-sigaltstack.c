/*
 * Preload library for objtool of Linux 7.x. alpine/APKBUILD.in uses it only for objtool.
 *
 * objtool gives sigaltstack() a stack of SIGSTKSZ bytes. With musl, SIGSTKSZ is 8192. On a CPU
 * with AMX, the kernel needs a larger stack (AT_MINSIGSTKSZ, for example 11952), and musl refuses
 * the stack. Then objtool stops with "sigaltstack failed: Out of memory".
 *
 * This sigaltstack() replaces a stack that is too small with a stack of
 * AT_MINSIGSTKSZ + SIGSTKSZ bytes. The upstream fix uses the same size: Linux tip commit
 * 244c6190fc44 ("objtool: Fix signal handler stack size calculation").
 * Remove this file when the Alpine kernels contain the upstream fix.
 */
#define _GNU_SOURCE
#include <errno.h>
#include <signal.h>
#include <stdlib.h>
#include <sys/auxv.h>
#include <sys/syscall.h>
#include <unistd.h>

#ifndef AT_MINSIGSTKSZ
#define AT_MINSIGSTKSZ 51
#endif

int sigaltstack(const stack_t *restrict ss, stack_t *restrict old)
{
	stack_t larger;

	if (ss && !(ss->ss_flags & SS_DISABLE)) {
		size_t size = getauxval(AT_MINSIGSTKSZ) + SIGSTKSZ;

		if (ss->ss_size < size) {
			larger = *ss;
			larger.ss_sp = malloc(size);
			if (!larger.ss_sp) {
				errno = ENOMEM;
				return -1;
			}
			larger.ss_size = size;
			ss = &larger;
		}
	}
	return syscall(SYS_sigaltstack, ss, old);
}
