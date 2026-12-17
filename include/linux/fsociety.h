/* SPDX-License-Identifier: GPL-2.0 */
/*
 * fsociety tuner (drivers/misc/fsociety_tuner.c): power profiles for the POCO F1.
 */
#ifndef _LINUX_FSOCIETY_H
#define _LINUX_FSOCIETY_H

#include <linux/types.h>

enum {
	FSOC_ECO,
	FSOC_BALANCED,
	FSOC_GAME,
};

#ifdef CONFIG_FSOCIETY_TUNER
bool fsociety_mglru_locked(void);
#else
static inline bool fsociety_mglru_locked(void) { return false; }
#endif

#endif /* _LINUX_FSOCIETY_H */
