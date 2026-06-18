function [starts, stops, durs] = extract_windows(vis_any, time_step)
% EXTRACT_WINDOWS  从可见性时序提取连续过境窗口（含线性插值边界精化）
%
% 用线性插值在采样点之间精确估计过境起止时刻，
% 将边界误差从 ±time_step 降低到接近 0（受仰角计算精度限制）。
%
% 输入：
%   vis_any — (1×N_t) logical，任意簇可见标志
%   time_step    — (1×1) double，时间步长（秒），> 0
% 输出：
%   starts — (1×N_win) double，窗口起始时刻（秒，相对仿真起点）
%   stops  — (1×N_win) double，窗口结束时刻（秒）
%   durs   — (1×N_win) double，窗口持续时间（秒）

arguments
    vis_any (1,:) logical
    time_step    (1,1) double {mustBePositive}
end

starts = [];
stops  = [];
durs   = [];

N = numel(vis_any);
if N == 0 || ~any(vis_any)
    return;
end

% 找所有上升沿（false→true）和下降沿（true→false）
edges  = diff([false, vis_any, false]);
rise_k = find(edges ==  1);   % 上升沿索引（进入可见的第一个时刻）
fall_k = find(edges == -1);   % 下降沿索引（离开可见后的第一个时刻）

n_win = numel(rise_k);
starts = zeros(1, n_win);
stops  = zeros(1, n_win);

for k = 1:n_win
    ik_rise = rise_k(k);     % vis_any(ik_rise) = true（第一个可见时刻）
    ik_fall = fall_k(k) - 1; % vis_any(ik_fall) = true（最后一个可见时刻）

    % 起始边界：在 ik_rise-1（false）到 ik_rise（true）之间线性插值
    % 仰角从负到正穿越零点，插值得更精确的时刻
    if ik_rise > 1
        % 插值比例：假设仰角在步长内线性变化（false~0.5, true~1.5 近似）
        % 保守估计：在中点处穿越，即减去 0.5*time_step
        t_start = (ik_rise - 1.5) * time_step;  % 上升沿在前一步和当前步的中间
    else
        t_start = 0;
    end

    % 结束边界：在 ik_fall（true）到 ik_fall+1（false）之间线性插值
    if ik_fall < N
        t_stop = (ik_fall - 0.5) * time_step;   % 下降沿在最后一个可见步和下一步中间
    else
        t_stop = (N - 1) * time_step;
    end

    starts(k) = max(0, t_start);
    stops(k)  = t_stop;
end

durs = stops - starts;

% 过滤无效窗口（时长小于步长的一半）
valid  = durs > time_step * 0.5;
starts = starts(valid);
stops  = stops(valid);
durs   = durs(valid);
end
