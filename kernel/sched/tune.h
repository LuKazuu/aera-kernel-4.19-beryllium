
#ifdef CONFIG_SCHED_TUNE

#include <linux/reciprocal_div.h>

/*
 * System energy normalization constants
 */
struct target_nrg {
	unsigned long min_power;
	unsigned long max_power;
	struct reciprocal_value rdiv;
};

int schedtune_cpu_boost_with(int cpu, struct task_struct *p);
int schedtune_task_boost(struct task_struct *tsk);

int schedtune_prefer_idle(struct task_struct *tsk);

void schedtune_enqueue_task(struct task_struct *p, int cpu);
void schedtune_dequeue_task(struct task_struct *p, int cpu);

#else /* CONFIG_SCHED_TUNE */

#define schedtune_cpu_boost_with(cpu, p)  0
#define schedtune_task_boost(tsk) 0

#define schedtune_prefer_idle(tsk) 0

#define schedtune_enqueue_task(task, cpu) do { } while (0)
#define schedtune_dequeue_task(task, cpu) do { } while (0)

/*
 * Aera: without SchedTune, schedutil must still get the WALT
 * capacity-scaled util (cpu_util_freq fills walt_load nl/pl for
 * sugov_walt_adjust) clamped by uclamp. The old cpu_util_cfs()
 * fallback returned raw PELT util (0..1024 on every CPU) against
 * a per-CPU capacity max (~603 little / 1024 big), so the little
 * cluster saturated to fmax at ~47% PELT util and uclamp never
 * reached frequency selection at all.
 */
#define stune_util(cpu, other_util, walt_load)				\
	uclamp_rq_util_with(cpu_rq(cpu),				\
		min_t(unsigned long, SCHED_CAPACITY_SCALE,		\
		      cpu_util_freq(cpu, walt_load) + (other_util)),	\
		NULL)
#endif /* CONFIG_SCHED_TUNE */
