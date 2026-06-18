% MAIN  三星编队星座仿真统一入口（V3.2）
%
% 直接在 MATLAB 命令窗口输入 main 运行。
% 所有参数在 config.m 中设置，main.m 不覆盖任何配置参数。
%
% 如需临时修改参数，在命令行预设后运行：
%   cfg = config();
%   cfg.mode                     = "matlab_stk_compare";
%   cfg.constellation.N_clusters = 4;
%   cfg.coverage.global_coverage = true;
%   main
%
% 仿真模式（cfg.mode）：
%   "matlab"       — MATLAB 独立仿真（J2解析传播，单一规模）
%   "stk"          — STK 联合仿真（精确数值传播，单一规模）
%   "matlab_scale_compare" — MATLAB 多簇规模对比仿真（1/2/4/8 簇依次运行）
%   "matlab_stk_compare"      — 先 MATLAB 后 STK，自动对比两者仿真结果

%% ---- 路径初始化 ----
root_dir = fileparts(mfilename('fullpath'));
if isempty(root_dir)
    root_dir = pwd;
end
addpath(root_dir);
addpath(fullfile(root_dir, 'common'));
addpath(fullfile(root_dir, 'coverage'));
addpath(fullfile(root_dir, 'localization'));
addpath(fullfile(root_dir, 'configs'));
rehash toolboxcache;

%% ---- 加载配置 ----
if ~exist('cfg', 'var') || ~isa(cfg, 'SimConfig')
    cfg = config();
end

%% ---- 参数覆盖（如有需要在此处添加）----
cfg.mode                       = "matlab";
cfg.constellation.N_clusters   = 1;
cfg.coverage.global_coverage   = true;
cfg.coverage.global_lat_step   = 5;
cfg.coverage.global_lat_limit  = 85;

%% ---- 校验并打印配置 ----
cfg.validate();
disp(cfg);

%% ---- 模式分发 ----
switch cfg.mode

    case "matlab"
        fprintf('>> 启动纯 MATLAB 仿真模式...\n\n');
        origin = cd(root_dir);
        try
            sim_matlab(cfg);
        catch ME
            cd(origin); rethrow(ME);
        end
        cd(origin);

    case "stk"
        fprintf('>> 启动 STK 联合仿真模式...\n');
        fprintf('   [需要 STK 12.6 + Windows 环境]\n\n');
        % 将 output_dir 转为绝对路径，避免 cd 后路径错位
        if ~java.io.File(char(cfg.output.output_dir)).isAbsolute()
            cfg.output.output_dir = string(fullfile(root_dir, char(cfg.output.output_dir)));
        end
        stk_dir = fullfile(root_dir, 'stk_sim');
        origin  = cd(stk_dir);
        try
            stk_constellation_sim(cfg);
        catch ME
            cd(origin); rethrow(ME);
        end
        cd(origin);

    case "matlab_scale_compare"
        fprintf('>> 启动批量 MATLAB 仿真模式（1/2/4/8 簇对比）...\n\n');
        origin = cd(root_dir);
        try
            sim_matlab_scale_compare([1, 2, 4, 8], cfg);
        catch ME
            cd(origin); rethrow(ME);
        end
        cd(origin);

    case "matlab_stk_compare"
        fprintf('>> 启动对比仿真模式（MATLAB + STK）...\n');
        fprintf('   [STK 步骤需要 STK 12.6 + Windows 环境]\n\n');
        origin = cd(root_dir);
        try
            sim_matlab_stk_compare(cfg);
        catch ME
            cd(origin); rethrow(ME);
        end
        cd(origin);

end

fprintf('\n>> 仿真完成。结果已写入：%s\n\n', cfg.output.output_dir);
