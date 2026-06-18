function covered = point_in_beam(sat_pos_k, ground_ecef, cfg)
% POINT_IN_BEAM  判断地面点是否在卫星天线波束覆盖范围内（天线波束 + 仰角双重约束）
%
% 覆盖条件（两者均须满足）：
%   1. 天线波束约束：地面点在天线半波束角范围内（卫星视角）
%   2. 仰角约束：地面点对卫星的仰角 >= elev_min（地面点视角）
%
% 天线轴方向：固定指向星下点（nadir）。
% 偏轴角 θ 定义：卫星→地面点向量 与 卫星→星下点向量 的夹角。
%
% 输入：
%   sat_pos_k   (3,1) double  — 卫星 ECEF 位置（km），当前时刻
%   ground_ecef (3,1) double  — 地面点 ECEF 坐标（km）
%   params      (1,1) struct  — 仿真参数，需含：
%                               .elev_min    最低仰角门限（度）
%                               .R_E         地球半径（km）
%                               .antenna     AntennaConfig 对象
%                                 .half_angle  半波束角（度）
%                                 .beam_type   'conical'|'horn'
%
% 输出：
%   covered (1,1) logical — true = 该卫星覆盖该地面点

arguments (Input)
    sat_pos_k   (3,1) double
    ground_ecef (3,1) double
    cfg         (1,1) SimConfig
end

arguments (Output)
    covered (1,1) logical
end

%% 仰角判断（地面点视角）
rho_vec  = sat_pos_k - ground_ecef;          % 地面点→卫星方向
rho_norm = norm(rho_vec);
if rho_norm < 1e-6
    covered = false;
    return;
end
ground_n = ground_ecef / norm(ground_ecef);  % 地面点法向量（星下点方向）
el_rad   = asin(dot(rho_vec, ground_n) / rho_norm);
if el_rad < deg2rad(cfg.coverage.elev_min)
    covered = false;
    return;
end

%% 天线波束判断（卫星视角，天线轴指向星下点）
% 天线轴方向：卫星 → 地球中心（nadir）
nadir_vec   = -sat_pos_k / norm(sat_pos_k);  % 单位向量，指向星下
to_gnd_vec  = ground_ecef - sat_pos_k;       % 卫星 → 地面点
to_gnd_norm = norm(to_gnd_vec);

% 偏轴角（度）
cos_theta = dot(nadir_vec, to_gnd_vec / to_gnd_norm);
cos_theta = max(-1, min(1, cos_theta));       % 数值保护
theta_deg = rad2deg(acos(cos_theta));

%% 综合判断
covered = cfg.constellation.antenna.check_beam(theta_deg);
end
