# 三星编队星座覆盖性能仿真 V3.2

三星编队侦察星座对地覆盖性能仿真，支持两种仿真模式：

- **MATLAB 独立仿真**：J2 解析传播，快速估算，无需外部软件
- **STK 联合仿真**：STK 12.6 精确数值传播，高精度验证

---

## 环境要求

| 软件 | 版本 |
|------|------|
| MATLAB | R2025a 或更高（需支持 `arguments (Input/Output)` 语法） |
| STK | 12.6（仅 STK 联合仿真模式需要） |
| 操作系统 | Windows 10/11（STK COM 接口仅支持 Windows） |

---

## 目录结构

```
<工程根目录>/
├── common/                        ← 上级公共函数库（两种模式共用）
│   ├── SimParams.m                  全局仿真参数默认值
│   ├── gen_formation_const.m        生成三星编队轨道根数
│   ├── propagate_j2.m               J2 摄动解析传播器
│   ├── cluster_visibility.m         编队簇可见性计算
│   ├── lla2ecef_custom.m            大地坐标转 ECEF（WGS84）
│   ├── plot_fom_bar.m               区域覆盖散点图绘制
│   └── ...                          其他工具函数
│
└── vol2_constellation/            ← 本工程目录
    ├── main.m                       唯一入口脚本
    ├── config.m                     用户配置文件（修改此文件设置仿真参数）
    ├── SimParams.m                  本级参数初始化（含天线默认值）
    ├── build_sim_params.m           SimConfig → params struct 转换
    │
    ├── configs/              配置类定义
    │   ├── SimConfig.m                顶层配置类（含 validate/disp）
    │   ├── ConstellationConfig.m      星座与编队参数（含天线）
    │   ├── CoverageConfig.m           覆盖分析参数
    │   ├── AntennaConfig.m            天线配置类（圆锥/喇叭波束）
    │   ├── TimespanConfig.m           仿真时段
    │   ├── OutputConfig.m             输出控制
    │   └── StkConfig.m               STK 专用参数
    │
    ├── sim_matlab.m                 MATLAB 独立仿真主流程（单一规模）
    ├── sim_matlab_stk_compare.m     MATLAB 与 STK 对比仿真
    ├── sim_matlab_scale_compare.m   MATLAB 多簇规模对比仿真
    ├── sim_matlab_scale_compare_plot.m  规模对比绘图
    ├── calc_groundpoint_stats.m     六地面点三星共视过境统计
    ├── calc_grid_coverage.m         区域网格覆盖统计
    ├── calc_global_coverage.m       全球网格覆盖统计
    ├── calc_point_coverage.m        单格点覆盖统计（区域/全球共用）
    ├── calc_monitored_area.m        时均瞬时覆盖面积（球冠解析公式）
    ├── calc_formation_cep.m         TDOA 定位 CEP50 估算
    ├── point_in_beam.m              地面点是否在卫星天线波束内
    ├── print_point_coverage_detail.m  单时刻单簇三星覆盖面积详情
    ├── print_summary.m              仿真结果汇总打印
    │
    ├── gen_global_grid.m            全球等面积格点生成
    ├── gen_region_grid.m            圆形区域格点生成
    ├── interval_union.m             区间并集（合并过境窗口）
    ├── extract_windows.m            从布尔时序提取过境窗口
    ├── epsec_to_datetime.m          EpSec → yyyy-MM-dd HH:mm:ss
    ├── build_sim_params.m           配置对象转仿真参数 struct
    │
    ├── plot_all.m                   MATLAB 仿真完整图集
    ├── plot_coverage_map.m          区域覆盖质量散点图（共用）
    ├── plot_global_coverage_map.m   全球覆盖质量地图（等经纬度投影）
    ├── plot_groundpoint_stats.m     六地面点统计柱状图（共用）
    ├── plot_pass_comparison.m       两仿真过境详情时间轴对比图
    ├── sim_matlab_scale_compare_plot.m  多规模批量对比图
    ├── read_pass_csv.m              读取过境详情 CSV
    ├── sim_matlab_scale_compare.m   MATLAB 多簇规模对比仿真
    │
    ├── export_csv.m                 MATLAB 仿真结果导出 CSV
    │
    └── stk_sim/                   STK 联合仿真子模块
        ├── stk_constellation_sim.m  STK 仿真主入口
        ├── stk_build_scenario.m     构建 STK 场景（卫星/目标点/天线/覆盖区域）
        ├── stk_run_coverage.m       Coverage 分析（FOM + 格点 Access）
        ├── stk_run_access.m         六地面点三星共视过境时序
        ├── stk_run_chain.m          簇内基线统计
        ├── stk_export_results.m     导出图表与 CSV
        ├── stk_cleanup.m            保存场景/关闭 STK
        ├── compute_grid_access.m    格点逐一 Access 计算（区域/全球）
        ├── stk_connect.m            连接 STK 12 COM
        ├── stk_scale_compare.m      STK 多簇规模对比
        ├── stk_plot_comparison.m    批量对比结果绘图
        ├── create_sat.m             创建 STK J2 传播卫星
        ├── interval_intersect.m     区间交集（三星共视）
        ├── get_stk_intervals.m      读取 STK Access 时间窗口
        ├── get_or_create_fom.m      创建/复用 FOM 对象
        ├── read_fom_bypoint.m       读取 FOM 格点数据
        ├── utcg2datenum.m           UTCG 字符串转 datenum
        ├── epsec_to_datetime.m      EpSec 转时间字符串
        ├── role_to_ascii.m          编队角色名转 ASCII 缩写
        ├── estimate_baseline_raan.m  簇内基线估算
        └── get_windows_codepage.m 等  Windows 编码辅助
```

---

## 快速开始

### 1. 配置参数

编辑 `config.m`，所有参数均在此文件中设置：

```matlab
% 仿真模式
cfg.mode = "matlab";           % "matlab" 或 "stk"

% 星座规模
cfg.constellation.N_clusters = 4;        % 1 / 2 / 4 / 8

% 覆盖分析模式
cfg.coverage.global_coverage = false;    % false=区域分析，true=全球分析
```

### 2. 运行

```matlab
main
```

如需临时覆盖参数，在 `main.m` 的"参数覆盖"段修改，或在命令行预设后运行：

```matlab
cfg = config();
cfg.mode = "matlab";
cfg.constellation.N_clusters = 1;
cfg.coverage.global_coverage = true;
main
```

---

## 配置参数说明

### 星座与编队（`cfg.constellation`）

| 参数 | 默认值 | 说明 |
|------|--------|------|
| `N_clusters` | `4` | 编队簇数，可选 1/2/4/8 |
| `orbit_height` | `550` | 轨道高度（km） |
| `inclination` | `55` | 轨道倾角（度） |
| `RAAN_spacing` | `45` | 相邻簇升交点赤经间隔（度） |
| `baseline_along` | `150` | 沿迹基线（km），TDOA 定位主要参数 |
| `baseline_cross` | `80` | 法向基线（km） |
| `antenna.beam_type` | `"conical"` | 天线类型：`"conical"`（圆锥）或 `"horn"`（喇叭） |
| `antenna.half_angle` | `35` | 半波束角（度）：圆锥=几何半锥角，喇叭=3dB半波束宽度 |

**天线说明**：默认 35° 半波束角小于地平线对应最大半锥角（67°），天线约束有效。35° 对应地面仰角约 51.5°，覆盖半径约 394 km（单星覆盖面积约 4.9×10⁵ km²，为 5° 仰角限制时的 3.7%）。

### 覆盖分析（`cfg.coverage`）

| 参数 | 默认值 | 说明 |
|------|--------|------|
| `elev_min` | `5` | 最低仰角门限（度），与 STK 仿真保持一致 |
| `global_coverage` | `false` | `false`=区域分析，`true`=全球分析 |
| `center_lat` | `35` | 区域分析中心纬度（度） |
| `center_lon` | `115` | 区域分析中心经度（度） |
| `radius` | `8` | 区域分析半径（度，约 888 km） |
| `grid_step` | `1.0` | 区域分析网格步长（度） |
| `global_lat_step` | `5` | 全球分析纬度步长（度），经度步长按等面积自动推算 |
| `global_lat_limit` | `85` | 全球分析纬度上限（度），格点范围为 ±85° |

**全球分析格点数与耗时参考（4 簇 MATLAB 模式）：**

| `global_lat_step` | 格点数 | MATLAB 耗时 | STK 耗时 |
|-------------------|--------|-------------|---------|
| `10°` | ~404 | < 1 min | ~10 min |
| `5°`（推荐） | ~1632 | ~30 min | ~40 min |
| `3°` | ~4536 | ~90 min | ~2 h |

**覆盖半径与步长的关系**：步长须小于单星覆盖半径（550 km/5° 仰角约 18.5°），10° 以内均可接受。

### 仿真时段（`cfg.timespan`）

| 参数 | 默认值 | 说明 |
|------|--------|------|
| `t_start` | `'21 Mar 2024 00:00:00.000'` | 起始时刻（STK UTCG 格式） |
| `t_stop` | `'22 Mar 2024 00:00:00.000'` | 结束时刻 |
| `time_step` | `10` | 仿真时间步长（秒） |

### 输出控制（`cfg.output`）

| 参数 | 默认值 | 说明 |
|------|--------|------|
| `output_dir` | `'results'` | 结果输出目录 |

### STK 专用（`cfg.stk`）

| 参数 | 默认值 | 说明 |
|------|--------|------|
| `scenario_name` | `'Formation_Const'` | STK 场景名称 |
| `cleanup` | `false` | 仿真后是否关闭 STK |

---

## 输出文件说明

仿真完成后，结果保存在 `cfg.output.output_dir`（默认 `results/`）：

### 图表

| 文件 | 内容 |
|------|------|
| `图1_覆盖地图_04簇.png` | 区域/全球覆盖质量地图（左：过境次数，右：平均重访间隔；绿=好，红=差） |
| `图2_过境统计_04簇.png` | 六地面点三星共视过境统计柱状图（次数/时长/重访间隔） |
| `图3_覆盖时序_04簇.png` | 三星编队可见性时序 + 覆盖面积时序（MATLAB 模式独有） |
| `图4_CEP_04簇.png` | TDOA 定位 CEP50 时序与分布（MATLAB 模式独有） |

### CSV 数据文件

| 文件 | 内容 |
|------|------|
| `地面点过境分析_04簇.csv` | 六地面点汇总：过境次数、均值/最大时长、均值/最大重访间隔 |
| `地面点过境详情_04簇.csv` | 六地面点逐窗口记录：编号、名称、坐标、起始时间（`yyyy-MM-dd HH:mm:ss`）、结束时间、时长（秒） |
| `区域覆盖分析_04簇.csv` | 第1部分：覆盖面积/基线参数；第2部分：所有格点过境统计 |
| `区域覆盖详情_04簇.csv` | 所有格点逐窗口记录 |
| `编队基线分析_04簇.csv` | 各簇内三星基线距离（TDOA 定位精度参数） |

**CSV 编码**：所有文件写入 UTF-8 BOM，Excel 直接打开中文正常显示。

---

## 覆盖判断逻辑

覆盖（三星共视）需同时满足两个条件：

1. **仰角约束**（地面视角）：地面点看卫星的仰角 ≥ `elev_min`
2. **天线波束约束**（卫星视角）：地面点在卫星天线波束内，即偏轴角 ≤ `antenna.half_angle`

```
偏轴角 θ = 卫星→星下点方向 与 卫星→地面点方向 的夹角
```

三星共视要求同一簇三颗星同时满足覆盖条件。由于三星基线（~150 km）远小于覆盖圆半径（~2059 km），基线占比仅 7%，三星覆盖交集占单星覆盖面积的 95% 以上。仿真中用 leader 星代表整簇进行格点统计，误差 < 1%。

---

## 两种仿真模式的差异

| 指标 | MATLAB 独立仿真 | STK 联合仿真 |
|------|----------------|-------------|
| 传播器 | J2 解析解 | 精确数值积分（J2~J6 + 大气阻力等） |
| 地球模型 | 球形地球 | WGS84 椭球 |
| 计算速度 | 快（分钟级） | 慢（小时级） |
| 过境时长偏差 | 比 STK 偏长约 4–6% | 基准 |
| 过境次数偏差 | 低纬度可能偏少（擦边过境丢失） | 基准 |

**统计口径已对齐**：两种模式均使用三星共视 + `interval_union` 合并相连窗口 + 真实空档计重访间隔。

---

## 关键工具函数

### `plot_pass_comparison` — 过境窗口对比图

对比两个过境详情 CSV 文件：

```matlab
plot_pass_comparison( ...
    'results_matlab/地面点过境详情_04簇.csv', ...
    'results_stk/地面点过境详情_04簇.csv', ...
    label_a='MATLAB J2', label_b='STK 精确', ...
    save_fig=true, output_dir='matlab_stk_compare')
```

时间轴按 `seg_h`（默认6小时）分行，A（蓝）在上、B（橙）在下，图例显示独有次数与重叠次数。

### `print_point_coverage_detail` — 单时刻三星覆盖详情

```matlab
% 仿真完成后，用工作区变量手动调用
% 分析第 500 个时刻，第 2 簇
print_point_coverage_detail(sat_pos, sats, params, t_vec, 500, 2);
```

输出三颗星的星下点坐标、星间基线、单星球冠面积、三星并集与交集面积（Monte Carlo，N=500000）。

---

## STK 联合仿真关键设计

### 仿真流程

```
main → stk_constellation_sim
    ├─ stk_connect          连接/启动 STK 12，设置 UserControl=1
    ├─ stk_build_scenario   构建场景：卫星（J2传播）+ 天线Sensor + 地面目标点 + 覆盖区域
    ├─ stk_run_coverage     Coverage 分析 + 格点逐一 Access 计算
    ├─ stk_run_access       六地面点三星共视（三路 Access 取交集 + interval_union 合并）
    ├─ stk_run_chain        簇内基线统计
    ├─ stk_export_results   导出图表与 CSV
    └─ stk_cleanup          保存场景，按 cleanup 参数决定是否关闭 STK
```

### 天线（STK Sensor）

`stk_build_scenario` 为每颗卫星创建 `eSensor` 对象：

- `conical` 类型：使用 `SetPatternSimpleCone(half_angle)`
- `horn` 类型：使用 `SetPatternSimpleCone` + 尝试设置 `Gaussian` 增益模式（STK 版本相关）

### 全球分析

`global_coverage=true` 时：

- STK `CoverageDefinition` 设置 `BoundsType='eBoundsGlobal'`
- 格点由 `gen_global_grid(global_lat_step, global_lat_limit)` 生成等面积全球格点（经度步长 = `lat_step / cos(lat)`）

### COM API 关键经验

| 操作 | 正确方式 |
|------|---------|
| 创建对象 | `Children.New('eAreaTarget', name)`（字符串枚举） |
| 圆形区域 | `AreaType='eEllipse'` + `Position.AssignGeodetic` |
| 仰角约束 | `pt.AccessConstraints.AddConstraint('eCstrElevationAngle')` |
| 传播器 | `SetPropagatorType('ePropagatorJ2Perturbation')` |
| 场景保存 | `root.SaveScenarioAs(absolutePath)`（需绝对路径） |
| STK 保持运行 | `app.UserControl = 1` |

---

## 常见问题

**Q：运行 `main` 时报 `lla2ecef_custom` 找不到？**  
确认上级 `common/` 目录已加入路径。`main.m` 会自动执行 `addpath(fullfile(root_dir, '..', 'common'))`，若仍报错说明工作目录不对，确保在 `vol2_constellation/` 目录下运行 `main`。

**Q：修改 `config.m` 中的 `N_clusters` 没有效果？**  
检查 `main.m` 中是否有"参数覆盖"段覆盖了该值。如果有，修改或删除覆盖段，或直接在覆盖段修改。

**Q：运行后提示 `RAAN_spacing` 与 `N_clusters` 不匹配？**  
修改 `config.m` 中 `RAAN_spacing = 360 / N_clusters`，1 簇时该警告自动跳过。

**Q：CSV 时间格式是什么？**  
起始/结束时间格式为 `yyyy-MM-dd HH:mm:ss`（UTC），时长单位为秒。两种仿真输出格式完全一致。

**Q：全球分析图只有少量格点（如106个）？**  
检查 `config.m` 中 `global_lat_limit` 是否被误设为小值（如10）。正确值应为85，格点范围为 ±85°。

**Q：STK 仿真后 STK 窗口自动关闭？**  
确认 `cfg.stk.cleanup = false`（默认），且 `stk_connect.m` 中有 `app.UserControl = 1`。

**Q：STK 对象名称或地图标签乱码？**  
卫星名（`C01_Ldr`）和目标点名（`P1_35N115E`）均为纯 ASCII，地图不会乱码。中文描述写入 `Description` 字段，不在地图渲染。

---

## 版本历史

| 版本 | 主要变更 |
|------|---------|
| V3.2 | 全面重构：SimConfig 面向对象配置、字段名语义化（`baseline_along`/`orbit_height` 等）、天线模型（`AntennaConfig`）、全球覆盖分析、全球等经纬度覆盖地图、过境窗口对比图、时间格式统一为 `yyyy-MM-dd HH:mm:ss`、MATLAB 与 STK 统计口径完全对齐 |
| V3.1 | STK 联合仿真模块；区域/地面点 CSV 分离；格点 Access 计算 |
| V3.0 | 初版三星编队仿真；J2 传播器；TDOA CEP 估算 |
