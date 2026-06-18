function [tri, n_sl, n_rc] = triple_visibility(sl_vis, rc_vis)
% TRIPLE_VISIBILITY  三方同视分析
%
% 三方同视条件：≥1 颗星链卫星可见 AND ≥2 颗侦察卫星同时可见。
%
% 输入：
%   sl_vis — (N_sl×N_t) logical，星链卫星可见性
%   rc_vis — (N_rc×N_t) logical，侦察卫星可见性
% 输出：
%   tri    — (1×N_t) logical，三方同视标志
%   n_sl   — (1×N_t) double，每时刻可见星链卫星数
%   n_rc   — (1×N_t) double，每时刻可见侦察卫星数

arguments
    sl_vis (:,:) logical
    rc_vis (:,:) logical
end

n_sl = sum(sl_vis, 1);
n_rc = sum(rc_vis, 1);
tri  = (n_sl >= 1) & (n_rc >= 2);
end
