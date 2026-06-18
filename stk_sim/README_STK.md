# STK 联合仿真模块

本模块调用 STK 12.6 COM 接口，对三星编队星座进行精确覆盖性能仿真。

详细说明请参阅上级目录的 [README.md](../README.md)。

## 快速开始

在 `vol2_constellation/` 目录修改 `config.m`，设置 `cfg.mode = "stk"`，然后运行：

```matlab
main
```

## 模块文件

| 文件 | 功能 |
|------|------|
| `stk_constellation_sim.m` | STK 仿真主入口，调度各子模块 |
| `stk_connect.m` | 连接/启动 STK 12，设置 `UserControl=1` 防止意外关闭 |
| `stk_build_scenario.m` | 构建场景：卫星（J2传播）+ 天线 Sensor + 地面目标点（含仰角约束）+ 覆盖区域 |
| `stk_run_coverage.m` | Coverage 分析（FOM）+ 格点逐一 Access 计算，支持区域/全球两种模式 |
| `stk_run_access.m` | 六地面点三星共视（三路 Access 取交集 + `interval_union` 合并） |
| `stk_run_chain.m` | 簇内三星基线统计 |
| `stk_export_results.m` | 导出图表与 CSV，与 MATLAB 模式共用 `plot_coverage_map`/`plot_groundpoint_stats` |
| `stk_cleanup.m` | 保存 STK 场景，按 `cleanup` 参数决定是否退出 STK |
| `compute_grid_access.m` | 格点逐一 Access 计算（STK FOM DataProvider 返回0的替代方案），支持区域/全球 |
| `stk_scale_compare.m` | STK 多簇规模对比（1/2/4/8 簇） |

## 注意事项

- 仅支持 Windows（STK COM 接口限制）
- 全球分析（`global_lat_step=5°`，~1632 格点）约需 40 分钟
- 区域分析（`grid_step=1.0°`，~229 格点）约需 8 分钟
- STK FOM DataProvider 在当前配置下返回 0（已知问题），图表数据来自 `compute_grid_access` 的真实计算
