// SPDX-License-Identifier: GPL-3.0-or-later
#pragma once

#ifndef SYSLANG_LOGGING
#define SYSLANG_LOGGING 0
#endif

#if SYSLANG_LOGGING
void syslang_dbg_log(const char *fmt, ...);
#define SYSLANG_LOG(...) syslang_dbg_log(__VA_ARGS__)
#define SYSLANG_KLOG(...) syslang_dbg_log(__VA_ARGS__)
#else
#define SYSLANG_LOG(...) ((void)0)
#define SYSLANG_KLOG(...) ((void)0)
#endif
