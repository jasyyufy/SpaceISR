function print_summary(N_cl, cfg, p3_P1, area_mean, gp_stats, cep_stats)
% PRINT_SUMMARY  向命令窗口打印三星编队星座仿真结果汇总表
%
% 输入：
%   N_cl      — (1×1) double，编队簇数
%   cfg       — SimConfig 对象
%   p3_P1     — (1×1) double，P1 点编队侦察可见概率（%）
%   area_mean — (1×1) double，时均瞬时覆盖面积（km²）
%   gp_stats  — (6×1) struct 数组，calc_groundpoint_stats 输出
%   cep_stats — struct，calc_formation_cep 输出

arguments
    N_cl      (1,1) double {mustBePositive, mustBeInteger}
    cfg       (1,1) SimConfig
    p3_P1     (1,1) double
    area_mean (1,1) double {mustBeNonnegative}
    gp_stats  (:,1) struct
    cep_stats (1,1) struct
end
consts = Constants();
R_E = consts.R_E;


fprintf('\n================================================\n');
fprintf(' 三星编队星座仿真结果汇总（%d簇%d颗）\n', N_cl, 3*N_cl);
fprintf('================================================\n');
fprintf('编队基线：沿迹%.0fkm，法向%.0fkm，等效%.0fkm\n', ...
        cfg.constellation.baseline_along, cfg.constellation.baseline_cross, cfg.constellation.B_eff_km);
fprintf('P1编队侦察可见概率：%.1f%%\n', p3_P1);
A_earth = 4 * pi * R_E^2;
fprintf('时均瞬时覆盖面积：%.2e km²（约地球表面%.1f%%）\n', ...
        area_mean, area_mean/A_earth*100);
fprintf('TDOA定位CEP50中位：%.0fm（<200m：%.0f%%，<500m：%.0f%%）\n', ...
        cep_stats.median_m, cep_stats.frac_200m, cep_stats.frac_500m);
fprintf('\n典型地面点覆盖统计（24小时）：\n');
fprintf('%-20s %8s %10s %10s %10s %10s\n', ...
        '地面点','过境次数','平均时长(min)','最大时长(min)','平均重访(h)','最大重访(h)');
fprintf('%s\n', repmat('-',1,70));
for gi = 1:numel(gp_stats)
    g = gp_stats(gi);
    fprintf('%-20s %8d %10.1f %10.1f %10.1f %10.1f\n', ...
            g.name, g.n_passes, g.mean_dur_min, g.max_dur_min, ...
            g.mean_gap_min/60, g.max_gap_min/60);
end
end
