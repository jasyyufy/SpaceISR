function pt_stat = calc_point_coverage(lat, lon, name, leader_pos, time_step, elev_min, R_E, antenna)
% CALC_POINT_COVERAGE  计算单个格点的卫星覆盖统计（区域/全球分析公用）
%
% 统计口径与 STK / calc_groundpoint_stats 对齐：
%   各簇（leader 星代表）独立提取过境窗口，不合并跨簇重叠，
%   重访间隔定义为相邻窗口起始时间之差（过境周期）。
%
% 输入：
%   lat        (1,1) double         — 格点纬度（度）
%   lon        (1,1) double         — 格点经度（度）
%   name       (1,:) char|string    — 格点名称标签
%   leader_pos (N_cl,N_t,3) double  — 各簇 leader 星 ECEF 坐标（km）
%   time_step       (1,1) double         — 时间步长（秒）
%   elev_min     (1,1) double         — 最低仰角门限（度）
%   R_E        (1,1) double         — 地球半径（km）
%
% 输出：
%   pt_stat (1,1) struct，字段：
%     name, lat, lon, n_passes, windows [N×4: start,stop,dur,0],
%     mean_dur_min, min_dur_min, max_dur_min,
%     mean_gap_min, max_gap_min

arguments
    lat        (1,1) double
    lon        (1,1) double
    name       (1,:) {mustBeText}
    leader_pos (:,:,:) double
    time_step       (1,1) double {mustBePositive}
    elev_min     (1,1) double {mustBeNonnegative}
    R_E        (1,1) double {mustBePositive}
    antenna    (1,1) = AntennaConfig()   % 天线配置，默认圆锥70°
end
consts = Constants();
R_E = consts.R_E;


N_cl   = size(leader_pos, 1);
N_t    = size(leader_pos, 2);
el_rad = deg2rad(elev_min);

T_e = lla2ecef_custom(lat, lon, 0);
T_n = T_e / norm(T_e);

% ── 各簇独立提取窗口，不合并跨簇重叠 ────────────────────────────────
win_list = zeros(0, 3);   % [start_s, stop_s, dur_s]

for ci = 1:N_cl
    vis_ci = false(1, N_t);
    for k = 1:N_t
        rho = squeeze(leader_pos(ci, k, :)) - T_e;
        rn  = norm(rho);
        if rn < 1e-6, continue; end
        el_k = asin(dot(rho, T_n) / rn);
        if el_k >= el_rad
            % 天线波束约束（卫星视角）
            nadir_k   = -squeeze(leader_pos(ci,k,:)) / norm(squeeze(leader_pos(ci,k,:)));
            to_gnd    = T_e - squeeze(leader_pos(ci,k,:));
            cos_th    = max(-1,min(1, dot(nadir_k, to_gnd/norm(to_gnd))));
            theta_deg = rad2deg(acos(cos_th));
            vis_ci(k) = antenna.check_beam(theta_deg);
        end
    end
    [starts, stops, durs] = extract_windows(vis_ci, time_step);
    for k = 1:numel(durs)
        if durs(k) > 10
            win_list(end+1, :) = [starts(k), stops(k), durs(k)]; %#ok<AGROW>
        end
    end
end

if ~isempty(win_list)
    win_list = sortrows(win_list, 1);
end

n_win  = size(win_list, 1);
durs_s = win_list(:, 3);

% 重访间隔 = diff(起始时间)，与 STK 定义一致
if n_win > 1
    gaps_s = diff(win_list(:, 1));
else
    gaps_s = zeros(0, 1);
end

% windows 矩阵（兼容 STK 格式 [start, stop, dur, 0]）
win_mat = [win_list, zeros(n_win, 1)];

pt_stat.name         = char(name);
pt_stat.lat          = lat;
pt_stat.lon          = lon;
pt_stat.n_passes     = n_win;
pt_stat.windows      = win_mat;
pt_stat.mean_dur_min = mean(durs_s) / 60;
pt_stat.min_dur_min  = min([durs_s; Inf]) / 60;
pt_stat.max_dur_min  = max([durs_s; 0])   / 60;
pt_stat.mean_gap_min = mean(gaps_s) / 60;
pt_stat.max_gap_min  = max([gaps_s; 0]) / 60;
end
