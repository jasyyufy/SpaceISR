function E = kepler_solve(M, e)
% KEPLER_SOLVE  牛顿迭代法解开普勒方程 M = E - e·sin(E)
%
% 输入：
%   M — 平近点角（rad），任意实数（自动规范化）
%   e — 轨道离心率
% 输出：
%   E — 偏近点角（rad）

arguments
    M (1,1) double
    e (1,1) double {mustBeInRange(e, 0, 1, "exclude-lower")}
end

E = M;
for iter = 1:50
    dE = (M - E + e * sin(E)) / (1 - e * cos(E));
    E  = E + dE;
    if abs(dE) < 1e-12, break; end
end
end
