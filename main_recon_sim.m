% ======================================================
% 主程序：LEO侦察卫星对星链终端侦收与定位仿真
% 文件：main_recon_sim.m
%
% 对应文档：低轨卫星星座对地面通信终端监视与侦察技术方案 V2.0
%           第8章 MATLAB仿真分析
%
% 依赖函数（同目录）：
%   SimParams.m          — 全局参数
%   gen_starlink_const.m — 星链星座轨道根数
%   gen_recon_const.m    — 侦察星座轨道根数（12颗，4面×3颗）
%   propagate_j2.m       — J2摄动解析轨道传播
%   lla2ecef_custom.m    — 经纬高转ECEF（自定义，不依赖工具箱）
%   visibility.m         — 卫星对地面目标可见性
%   triple_visibility.m  — 三方同视分析
%   link_budget.m        — 侦收链路预算
%   sim_doppler_loc.m    — 单星多普勒定位精度（CRLB）
%   sim_tdoa_fdoa.m      — 双星TDOA/FDOA联合定位精度（CRLB）
%   plot_results.m       — 结果可视化
%
% 运行环境：MATLAB R2023a 或更高版本（无需额外工具箱）
% ======================================================

clear; clc; close all;

fprintf('================================================\n');
fprintf(' LEO侦察卫星对星链终端侦收与定位仿真 V2.0\n');
fprintf('================================================\n\n');

%% 1. 载入全局参数
params = SimParams();
fprintf('[1/6] 参数载入完成。目标点：(%.1f°N, %.1f°E)\n', ...
        params.lat_T, params.lon_T);
fprintf('      仿真时段：UTC 2024-03-21 00:00 ~ 06:00，步长%ds\n\n', ...
        round(params.dt * 86400));

%% 2. 生成轨道根数
sl_sats   = gen_starlink_const(params);   % 星链卫星子集
recon_sats = gen_recon_const(params);     % 侦察卫星（12颗）
fprintf('[2/6] 轨道根数生成：星链 %d 颗，侦察卫星 %d 颗\n\n', ...
        numel(sl_sats), numel(recon_sats));

%% 3. 轨道传播（J2摄动解析）
t_vec = params.t0 : params.dt : params.t1;
N_t   = numel(t_vec);
fprintf('[3/6] 开始轨道传播（共 %d 个时刻）...\n', N_t);
tic;
[sl_pos,  sl_vel]  = propagate_j2(sl_sats,   t_vec);
[rc_pos,  rc_vel]  = propagate_j2(recon_sats, t_vec);
fprintf('      轨道传播完成，耗时 %.1f s\n\n', toc);

%% 4. 可见性分析
fprintf('[4/6] 可见性分析...\n');
sl_vis              = visibility(sl_pos,  params.T_ecef, params.el_sl);
rc_vis              = visibility(rc_pos,  params.T_ecef, params.el_rc);
[tri_vis, n_sl, n_rc] = triple_visibility(sl_vis, rc_vis);

% 统计
p_rc1 = mean(n_rc >= 1) * 100;
p_rc2 = mean(n_rc >= 2) * 100;
p_rc3 = mean(n_rc >= 3) * 100;
p_tri = mean(tri_vis)   * 100;
fprintf('      单星可见概率：%.1f%%\n', p_rc1);
fprintf('      双星同时可见（三方同视）：%.1f%%\n', p_tri);
fprintf('      三星同时可见：%.1f%%\n\n', p_rc3);

%% 5. 侦收链路预算
fprintf('[5/6] 链路预算计算...\n');
SNR_dB = link_budget(rc_pos, sl_pos, rc_vis, tri_vis, params);

% 统计有效侦收时段（SNR > 门限）
snr_thresh = 3;   % dB
snr_max = max(SNR_dB, [], 1, 'omitnan');
p_detect = mean(snr_max > snr_thresh & tri_vis) / mean(tri_vis) * 100;
fprintf('      三方同视时段内SNR>%ddB概率：%.1f%%\n\n', snr_thresh, p_detect);

%% 6. 定位精度仿真
fprintf('[6/6] 定位精度仿真（CRLB）...\n');

% 单星多普勒定位
cep_doppler = sim_doppler_loc(rc_pos, rc_vel, rc_vis, params);

% 双星TDOA/FDOA联合定位
cep_tdoa_fdoa = sim_tdoa_fdoa(rc_pos, rc_vel, rc_vis, params);

% 统计（仅三方同视时段）
cep_tf_valid = cep_tdoa_fdoa(tri_vis & ~isnan(cep_tdoa_fdoa));
if ~isempty(cep_tf_valid)
    fprintf('      TDOA/FDOA定位 CEP₅₀ 中位值：%.0f m\n',   median(cep_tf_valid));
    fprintf('      TDOA/FDOA定位 CEP₅₀ <200m 概率：%.1f%%\n', ...
            mean(cep_tf_valid < 200) * 100);
    fprintf('      TDOA/FDOA定位 CEP₅₀ <500m 概率：%.1f%%\n', ...
            mean(cep_tf_valid < 500) * 100);
end
fprintf('\n');

%% 7. 可视化
fprintf('生成结果图表...\n');
plot_results(t_vec, n_sl, n_rc, tri_vis, SNR_dB, ...
             cep_doppler, cep_tdoa_fdoa, params);

fprintf('\n================================================\n');
fprintf(' 仿真完成\n');
fprintf('================================================\n');
