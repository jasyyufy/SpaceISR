function sim_matlab_scale_compare(N_list, cfg)
% SIM_MATLAB_SCALE_COMPARE  批量运行多规模纯 MATLAB 仿真并生成规模对比图
%
% 输入：
%   N_list (1,:) double — 要对比的簇数列表，元素须属于 {1,2,4,8}
%   cfg    (1,1) SimConfig — 基准配置对象（N_clusters 字段将被逐一覆盖）

arguments
    N_list (1,:) double {mustBeMember(N_list, [1, 2, 4, 8])}
    cfg    (1,1) SimConfig
end

fprintf('批量对比模式：%s 簇\n\n', num2str(N_list));
R = struct([]);

for ni = 1:numel(N_list)
    cfg_i = cfg;
    cfg_i.constellation.N_clusters  = N_list(ni);
    cfg_i.constellation.RAAN_spacing = 360 / N_list(ni);
    cfg_i.output.output_dir = fullfile(cfg.output.output_dir, ...
                                    sprintf('N%02dcl', N_list(ni)));
    if ~exist(cfg_i.output.output_dir, 'dir')
        mkdir(cfg_i.output.output_dir);
    end

    fprintf('\n── 仿真 %d/%d：%d 簇 ──\n', ni, numel(N_list), N_list(ni));
    sim_matlab(cfg_i);

    % 收集对比用汇总指标（从已保存结果中无法直接读取，由子函数返回）
    % 此处仅记录规模标签，sim_matlab_scale_compare_plot 从 sim_matlab_scale_compare 的工作区获取
    R(ni).N = N_list(ni);
end

sim_matlab_scale_compare_plot(R, cfg);
end
