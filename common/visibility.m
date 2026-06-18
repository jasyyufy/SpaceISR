function vis = visibility(sat_pos, T_ecef, el_min_deg)
% VISIBILITY  卫星群对地面目标的单星可见性（仰角门限判断）
%
% 输入：
%   sat_pos    — (N_sat×N_t×3) double，卫星 ECEF 位置（km）
%   T_ecef     — (3×1) double，目标点 ECEF 坐标（km）
%   el_min_deg — (1×1) double，最低仰角门限（度），[0, 90]
% 输出：
%   vis        — (N_sat×N_t) logical，true 表示可见

arguments
    sat_pos    (:,:,:) double
    T_ecef     (3,1)   double
    el_min_deg (1,1)   double {mustBeInRange(el_min_deg, 0, 90)}
end

[N_sat, N_t, ~] = size(sat_pos);
el_min  = deg2rad(el_min_deg);
T_norm  = T_ecef / norm(T_ecef);
vis     = false(N_sat, N_t);

for s = 1:N_sat
    for k = 1:N_t
        rho = squeeze(sat_pos(s,k,:)) - T_ecef;
        rn  = norm(rho);
        if rn < 1e-6, continue; end
        vis(s,k) = asin(dot(rho, T_norm) / rn) >= el_min;
    end
end
end
