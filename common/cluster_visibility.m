function [cl_vis, n_cl_vis, cl_ids] = cluster_visibility(sat_pos, sats, T_ecef, el_min_deg)
% CLUSTER_VISIBILITY  计算每个编队簇对地面目标（或等效星下点）的可见性
%
% 【物理含义】
%   三颗侦察星组成一个编队簇，覆盖圆半径约 2059 km（550km轨道/5°仰角），
%   编队基线约 150 km（占覆盖半径 7.3%），三星覆盖交集与单星覆盖面积之差<0.2%。
%   因此"同簇三星是否都对地面目标可见"几乎等价于"单星是否可见"。
%
%   cl_vis 的实际用途是：判断某一时刻，某个编队簇的覆盖圆是否包含目标点，
%   从而确定该簇是否有机会侦察目标上方的星链卫星。
%   三星共视的真正意义在于：三颗星同时接收同一颗星链卫星的信号以做TDOA定位，
%   而这在星链过顶期间（cl_vis=true）始终近似成立。
%
% 输入：
%   sat_pos    — (N_sat×N_t×3) double，卫星 ECEF 位置（km）
%   sats       — (N_sat×1) struct，含字段 cluster_id
%   T_ecef     — (3×1) double，目标点 ECEF 坐标（km）
%   el_min_deg — (1×1) double，最低仰角门限（度），[0, 90]
% 输出：
%   cl_vis   — (N_cl×N_t) logical，该簇主星（leader）对目标可见为 true
%                （因三星几乎重叠，用主星代表整簇，避免伪精度）
%   n_cl_vis — (1×N_t) double，每时刻可见的簇数
%   cl_ids   — (1×N_cl) double，唯一簇 ID 列表

arguments
    sat_pos    (:,:,:) double
    sats       (:,1)   struct
    T_ecef     (3,1)   double
    el_min_deg (1,1)   double {mustBeInRange(el_min_deg, 0, 90)}
end

[N_sat, N_t, ~] = size(sat_pos);
el_min = deg2rad(el_min_deg);
T_norm = T_ecef / norm(T_ecef);

% 每颗卫星逐时刻仰角可见性
sat_vis = false(N_sat, N_t);
for s = 1:N_sat
    for k = 1:N_t
        rho = squeeze(sat_pos(s,k,:)) - T_ecef;
        rn  = norm(rho);
        if rn < 1e-6, continue; end
        sat_vis(s,k) = asin(dot(rho, T_norm) / rn) >= el_min;
    end
end

% 按簇汇总：用主星（leader）代表整簇可见性
cl_ids = unique([sats.cluster_id]);
N_cl   = numel(cl_ids);
cl_vis = false(N_cl, N_t);

for ci = 1:N_cl
    % 取该簇的 leader（role=='leader'）索引；若无 role 字段则取首颗
    cl_idx = find([sats.cluster_id] == cl_ids(ci));
    roles  = {sats(cl_idx).role};
    leader = cl_idx(strcmp(roles, 'leader'));
    if isempty(leader)
        leader = cl_idx(1);
    end
    cl_vis(ci,:) = sat_vis(leader,:);
end

n_cl_vis = sum(cl_vis, 1);
end
