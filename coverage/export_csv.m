function export_csv(gp_stats, cep_stats, area_mean, cfg, output_dir, grid_stats)
% EXPORT_CSV  导出纯 MATLAB 仿真结果为 CSV 文件（V3.2）
%
% 地面点编号（g.name）与 STK InstanceName 保持一致（如 P1_35N115E）。
% 地面点名称（g.name）为中文描述（如 P1 中国中部）。
%
% 文件命名与 STK 联合仿真保持一致：
%   地面点过境分析_Ncl.csv  — 地面点汇总
%   地面点过境详情_Ncl.csv  — 逐窗口记录（含 yyyy-MM-dd HH:mm:ss 时间）
%   区域覆盖分析_Ncl.csv    — 覆盖面积+基线参数
%   仿真汇总_Ncl.csv        — 综合性能指标

arguments (Input)
    gp_stats  (:,1) struct
    cep_stats (1,1) struct
    area_mean (1,1) double {mustBeNonnegative}
    cfg       (1,1) SimConfig
    output_dir   (1,1) string
    grid_stats = []
end
t0 = juliandate(datetime(char(cfg.timespan.t_start), 'InputFormat','dd MMM yyyy HH:mm:ss.SSS','Locale','en_US'));


consts = Constants();

% 载入物理常数（全局变量）


N_cl = cfg.constellation.N_clusters;
od   = char(output_dir);
if ~exist(od, 'dir'), mkdir(od); end

%% ── 地面点过境分析（汇总）────────────────────────────────────────
f = -1;
try
    f = fopen(fullfile(od, sprintf('地面点过境分析_%02d簇.csv', N_cl)), 'w', 'n', 'UTF-8');
    fwrite(f, uint8([239 187 191]), 'uint8');
    fprintf(f, '=== 地面点过境分析（纯MATLAB J2传播，leader星代表整簇）===\n');
    fprintf(f, '地面点编号,地面点名称,纬度N,经度E,过境次数,平均时长min,最大时长min,平均重访h,最大重访h,三星共视率%%\n');
    for gi = 1:numel(gp_stats)
        g = gp_stats(gi);
        fprintf(f, '%s,%s,%.1f,%.1f,%d,%.1f,%.1f,%.2f,%.2f,%.1f\n', ...
                g.id, g.name, g.lat, g.lon, g.n_passes, ...
                g.mean_dur_min, g.max_dur_min, ...
                g.mean_gap_min/60, g.max_gap_min/60, g.p3_pct);
    end
catch ME
    fprintf('  警告：地面点过境分析写入失败：%s\n', ME.message);
end
if f ~= -1, fclose(f); end

%% ── 地面点过境详情（逐窗口）────────────────────────────────────
f2 = -1;
try
    f2 = fopen(fullfile(od, sprintf('地面点过境详情_%02d簇.csv', N_cl)), 'w', 'n', 'UTF-8');
    fwrite(f2, uint8([239 187 191]), 'uint8');
    fprintf(f2, '=== 地面点过境详情（纯MATLAB，各地面点按时间顺序的每次过境窗口）===\n');
    fprintf(f2, '地面点编号,地面点名称,纬度N,经度E,窗口序号,起始时间,结束时间,时长(s)\n');

    t0_jd = t0;

    for gi = 1:numel(gp_stats)
        g = gp_stats(gi);
        if ~isfield(g, 'windows') || isempty(g.windows), continue; end
        for k = 1:size(g.windows, 1)
            ep_start    = g.windows(k, 1);
            ep_end      = g.windows(k, 2);
            dur_s       = ep_end - ep_start;
            t_start_str = epsec_to_datetime(ep_start, t0_jd);
            t_end_str   = epsec_to_datetime(ep_end,   t0_jd);
            fprintf(f2, '%s,%s,%.1f,%.1f,%d,%s,%s,%.0f\n', ...
                    g.id, g.name, g.lat, g.lon, k, ...
                    t_start_str{1}, t_end_str{1}, dur_s);
        end
    end
catch ME
    fprintf('  警告：地面点过境详情写入失败：%s\n', ME.message);
end
if f2 ~= -1, fclose(f2); end

%% ── 区域覆盖分析 ─────────────────────────────────────────────────
el_rad = deg2rad(cfg.coverage.elev_min);
orbit_height  = cfg.constellation.orbit_height;
rho    = acos(consts.R_E * cos(el_rad) / (consts.R_E + orbit_height)) - el_rad;
A_sing = 2 * pi * consts.R_E^2 * (1 - cos(rho));

f3 = -1;
try
    f3 = fopen(fullfile(od, sprintf('区域覆盖分析_%02d簇.csv', N_cl)), 'w', 'n', 'UTF-8');
    fwrite(f3, uint8([239 187 191]), 'uint8');
    fprintf(f3, '第1部分：星座覆盖区域\n');
    fprintf(f3, '参数,数值,单位,说明\n');
    fprintf(f3, '轨道高度,%.0f,km,LEO轨道\n',                orbit_height);
    fprintf(f3, '最低仰角约束,%.0f,deg,\n',                   cfg.coverage.elev_min);
    fprintf(f3, '单簇覆盖面积,%.3e,km2,单个编队leader星球冠\n', A_sing);
    fprintf(f3, '沿迹基线L_T,%.0f,km,TDOA定位关键参数\n',       cfg.constellation.baseline_along);
    fprintf(f3, '法向基线L_N,%.0f,km,\n',                      cfg.constellation.baseline_cross);
    fprintf(f3, '等效基线B_eff,%.0f,km,均方根等效基线\n',        cfg.constellation.B_eff_km);
    fprintf(f3, '时均编队覆盖面积,%0.3e,km2,%d簇leader星球冠并集（时均）\n', area_mean, N_cl);
    if ~isempty(grid_stats)
        fprintf(f3, '\n第2部分：区域网格点覆盖统计（%.1f度分辨率，%.0f度半径）\n', ...
                cfg.coverage.grid_step, cfg.coverage.radius);
        fprintf(f3, '网格点编号,纬度N,经度E,过境次数,均时长min,最小时长min,最大时长min,均重访min,最大重访min\n');
    else
        fprintf(f3, '\n第2部分：地面点覆盖统计（无格点数据）\n');
        fprintf(f3, '地面点编号,纬度N,经度E,过境次数,均时长min,最小时长min,最大时长min,均重访min,最大重访min\n');
    end
    src = gp_stats;
    if ~isempty(grid_stats), src = grid_stats; end
    for gi = 1:numel(src)
        g = src(gi);
        fprintf(f3, '%s,%.1f,%.1f,%d,%.2f,%.2f,%.2f,%.2f,%.2f\n', ...
                g.name, g.lat, g.lon, g.n_passes, ...
                g.mean_dur_min, g.min_dur_min, g.max_dur_min, ...
                g.mean_gap_min, g.max_gap_min);
    end
catch ME
    fprintf('  警告：区域覆盖分析写入失败：%s\n', ME.message);
end
if f3 ~= -1, fclose(f3); end

%% ── 仿真汇总（综合性能指标）─────────────────────────────────────
f4 = -1;
try
    f4 = fopen(fullfile(od, sprintf('仿真汇总_%02d簇.csv', N_cl)), 'w', 'n', 'UTF-8');
    fwrite(f4, uint8([239 187 191]), 'uint8');
    fprintf(f4, '指标,数值,单位\n');
    fprintf(f4, '星座规模,%d,簇（%d颗）\n',      N_cl, 3*N_cl);
    fprintf(f4, '沿迹基线L_T,%.0f,km\n',         cfg.constellation.baseline_along);
    fprintf(f4, '法向基线L_N,%.0f,km\n',          cfg.constellation.baseline_cross);
    fprintf(f4, '等效基线B_eff,%.0f,km\n',         cfg.constellation.B_eff_km);
    fprintf(f4, '时均编队覆盖面积,%.2e,km2\n',      area_mean);
    fprintf(f4, 'TDOA CEP50中位值,%.0f,m\n',       cep_stats.median_m);
    fprintf(f4, 'CEP50<200m概率,%.1f,%%\n',         cep_stats.frac_200m);
    fprintf(f4, 'CEP50<500m概率,%.1f,%%\n',         cep_stats.frac_500m);
catch ME
    fprintf('  警告：仿真汇总写入失败：%s\n', ME.message);
end
if f4 ~= -1, fclose(f4); end

fprintf('\n结果 CSV 已保存至：%s/\n', od);
end
