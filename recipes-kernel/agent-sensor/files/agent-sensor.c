// SPDX-License-Identifier: GPL-2.0
/*
 * agent-sensor: minimal platform driver used to demo agent-assisted porting.
 * Written against Linux 6.6 APIs.
 */
#include <linux/module.h>
#include <linux/of.h>
#include <linux/platform_device.h>
#include <linux/string.h>
#include <linux/timer.h>

#define DRV_REV 1

struct agent_sensor {
	struct device *dev;
	struct timer_list timer;
	char label[16];
	u32 scale;
};

static void agent_sensor_sample(struct timer_list *t)
{
	struct agent_sensor *as = from_timer(as, t, timer);

	dev_info(as->dev, "%s sample=%u\n", as->label, 42 * as->scale);
}

static int agent_sensor_probe(struct platform_device *pdev)
{
	struct device_node *np = pdev->dev.of_node;
	const char *label = "unknown";
	struct agent_sensor *as;

	as = devm_kzalloc(&pdev->dev, sizeof(*as), GFP_KERNEL);
	if (!as)
		return -ENOMEM;

	as->dev = &pdev->dev;
	of_property_read_string(np, "label", &label);
	strlcpy(as->label, label, sizeof(as->label));
	if (of_property_read_u32(np, "demo,scale", &as->scale))
		return dev_err_probe(&pdev->dev, -EINVAL, "missing demo,scale\n");

	platform_set_drvdata(pdev, as);
	timer_setup(&as->timer, agent_sensor_sample, 0);
	mod_timer(&as->timer, jiffies + HZ);

	dev_info(&pdev->dev, "rev=%d label=%s scale=%u\n",
		 DRV_REV, as->label, as->scale);
	return 0;
}

static int agent_sensor_remove(struct platform_device *pdev)
{
	struct agent_sensor *as = platform_get_drvdata(pdev);

	del_timer_sync(&as->timer);
	return 0;
}

static const struct of_device_id agent_sensor_of_match[] = {
	{ .compatible = "demo,agent-sensor" },
	{ }
};
MODULE_DEVICE_TABLE(of, agent_sensor_of_match);

static struct platform_driver agent_sensor_driver = {
	.probe = agent_sensor_probe,
	.remove = agent_sensor_remove,
	.driver = {
		.name = "agent-sensor",
		.of_match_table = agent_sensor_of_match,
	},
};
module_platform_driver(agent_sensor_driver);

MODULE_DESCRIPTION("Minimal demo driver for agent-assisted porting");
MODULE_LICENSE("GPL");
