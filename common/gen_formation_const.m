function sats = gen_formation_const(params)
% GEN_FORMATION_CONST  生成三星编队星座轨道根数（V3.2）
%
% 每簇三颗卫星：
%   S1（主星 leader）       — 标称轨道
%   S2（前向从星 fore）     — 沿迹超前 baseline_along km
%   S3（侧向从星 cross）    — 沿迹超前 baseline_along/2 km，倾角微调产生法向偏置 baseline_cross km
%
% 输入：
%   params — SimParams() 返回的 struct
% 输出：
%   sats   — (3·N_clusters × 1) struct 数组
%            字段：a, e, i(rad), RAAN(rad), w(rad), M0(rad),
%                  epoch(JD), cluster_id, role

arguments
    params (1,1) struct
end

mu   = params.mu;
R_E  = params.R_E;
h    = params.orbit_height;
inc  = deg2rad(params.inclination);
a    = R_E + h;                  % km，半长轴

% 基线对应相位偏移（rad）
L_T      = params.baseline_along;
L_N      = params.baseline_cross;
dM_T     = L_T / a;             % 沿迹 baseline_along 对应相位差
dM_h     = L_T / (2*a);         % 沿迹 baseline_along/2
di_cross = L_N / a;             % 倾角微调近似法向偏置（rad）

N_cl      = params.N_clusters;
N_pl      = params.N_planes;
RAAN_step = deg2rad(params.RAAN_spacing);

N_total = 3 * N_cl;
s0 = struct('a', a, 'e', 1e-4, 'i', inc, ...
            'RAAN', 0, 'w', 0, 'M0', 0, ...
            'epoch', params.t0, ...
            'cluster_id', 0, 'role', 'leader');
sats = repmat(s0, N_total, 1);

idx           = 1;
clusters_done = 0;

for pl = 0:N_pl-1
    RAAN         = pl * RAAN_step;
    n_cl_plane   = N_cl / N_pl;

    for cl = 0:n_cl_plane-1
        M0_leader = cl * (2*pi / n_cl_plane);
        cl_id     = clusters_done + cl + 1;

        % S1：主星
        sats(idx).RAAN       = RAAN;
        sats(idx).M0         = M0_leader;
        sats(idx).cluster_id = cl_id;
        sats(idx).role       = 'leader';
        idx = idx + 1;

        % S2：前向从星（沿迹超前 baseline_along）
        sats(idx).RAAN       = RAAN;
        sats(idx).M0         = mod(M0_leader + dM_T, 2*pi);
        sats(idx).cluster_id = cl_id;
        sats(idx).role       = 'follower_fore';
        idx = idx + 1;

        % S3：侧向从星（沿迹 baseline_along/2 + 倾角偏置 di 近似法向 baseline_cross）
        sats(idx).RAAN       = RAAN;
        sats(idx).i          = inc + di_cross;
        sats(idx).M0         = mod(M0_leader + dM_h, 2*pi);
        sats(idx).cluster_id = cl_id;
        sats(idx).role       = 'follower_cross';
        idx = idx + 1;
    end
    clusters_done = clusters_done + n_cl_plane;
end
end
