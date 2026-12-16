// SPDX-License-Identifier: GPL-2.0
/*
 * Dummy SchedTune cgroup controller.
 *
 * When uclamp replaces SchedTune (SCHED_TUNE depends on !UCLAMP_TASK),
 * the schedtune cgroup disappears and ROM init scripts that write to
 * /dev/stune/<group>/boost or prefer_idle fail.  This dummy controller
 * recreates those nodes, accepts and discards every write, and always
 * reads back 0.  It has no effect on scheduling; uclamp remains the
 * mechanism that actually applies.
 *
 * Based on the SCHED_TUNE_DUMMY implementation in the Miru SDM845
 * kernel (meuira/xiaomi_sdm845_miru_kernel), with the group limit
 * raised to match real SchedTune (16 classes) and the allocated-group
 * bookkeeping fixed so slots are actually tracked and released.
 */

#include <linux/cgroup.h>
#include <linux/kernel.h>
#include <linux/slab.h>

#define BOOSTGROUPS_COUNT	16

struct schedtune {
	struct cgroup_subsys_state css;
	int boost;
	int prefer_idle;
};

static struct schedtune root_schedtune = {
	.boost		= 0,
	.prefer_idle	= 0,
};

static struct schedtune *allocated_group[BOOSTGROUPS_COUNT] = {
	&root_schedtune,
};

static inline struct schedtune *css_st(struct cgroup_subsys_state *css)
{
	return container_of(css, struct schedtune, css);
}

static u64 prefer_idle_read(struct cgroup_subsys_state *css,
			    struct cftype *cft)
{
	return 0;
}

static int prefer_idle_write(struct cgroup_subsys_state *css,
			     struct cftype *cft, u64 prefer_idle)
{
	return 0;
}

static s64 boost_read(struct cgroup_subsys_state *css, struct cftype *cft)
{
	return 0;
}

static int boost_write(struct cgroup_subsys_state *css, struct cftype *cft,
		       s64 boost)
{
	return 0;
}

static struct cftype files[] = {
	{
		.name		= "boost",
		.read_s64	= boost_read,
		.write_s64	= boost_write,
	},
	{
		.name		= "prefer_idle",
		.read_u64	= prefer_idle_read,
		.write_u64	= prefer_idle_write,
	},
	{ }	/* terminate */
};

static struct cgroup_subsys_state *
schedtune_css_alloc(struct cgroup_subsys_state *parent_css)
{
	struct schedtune *st;
	int idx;

	if (!parent_css)
		return &root_schedtune.css;

	/* Allow only single level hierarchies, like real SchedTune. */
	if (parent_css != &root_schedtune.css) {
		pr_err("Nested SchedTune boosting groups not allowed\n");
		return ERR_PTR(-ENOMEM);
	}

	for (idx = 1; idx < BOOSTGROUPS_COUNT; ++idx)
		if (!allocated_group[idx])
			break;
	if (idx == BOOSTGROUPS_COUNT) {
		pr_err("Trying to create more than %d SchedTune boosting groups\n",
		       BOOSTGROUPS_COUNT);
		return ERR_PTR(-ENOSPC);
	}

	st = kzalloc(sizeof(*st), GFP_KERNEL);
	if (!st)
		return ERR_PTR(-ENOMEM);

	allocated_group[idx] = st;
	return &st->css;
}

static void schedtune_css_free(struct cgroup_subsys_state *css)
{
	struct schedtune *st = css_st(css);
	int idx;

	if (st == &root_schedtune)
		return;

	for (idx = 1; idx < BOOSTGROUPS_COUNT; ++idx)
		if (allocated_group[idx] == st)
			allocated_group[idx] = NULL;

	kfree(st);
}

struct cgroup_subsys schedtune_cgrp_subsys = {
	.css_alloc	= schedtune_css_alloc,
	.css_free	= schedtune_css_free,
	.legacy_cftypes	= files,
	.early_init	= 1,
};
