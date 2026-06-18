function stk_constellation_sim(cfg)
% STK_CONSTELLATION_SIM  三星编队星座 STK 12 仿真入口（V3.2）
%
% 以 SimConfig 对象为唯一输入，完整执行 STK 联合仿真流水线：
%   stk_connect → stk_build_scenario → stk_run_coverage
%   → stk_run_access → stk_run_chain → stk_export_results → stk_cleanup
%
% 输入：
%   cfg (1,1) SimConfig — 仿真配置对象（由 config.m 实例化）
%
% STK 专用参数位于 cfg.stk（StkConfig 对象）：
%   cfg.stk.scenario_name — 场景名称
%   cfg.stk.cleanup       — 仿真后是否关闭 STK

arguments
    cfg (1,1) SimConfig
end

base = fullfile(fileparts(mfilename('fullpath')), '..');
addpath(base);
addpath(fullfile(base, 'common'));
addpath(fullfile(base, 'coverage'));
addpath(fullfile(base, 'localization'));
addpath(fullfile(base, 'configs'));
rehash toolboxcache;   % 清除函数缓存，确保使用最新版本的同名函数

%% ---- 批量对比模式 ----
%% ---- 单规模仿真主流程 ----
c   = cfg.constellation;
out = cfg.output;
sk  = cfg.stk;

if ~exist(out.output_dir, 'dir'), mkdir(out.output_dir); end

fprintf('================================================\n');
fprintf(' STK 12 三星编队星座仿真（%d簇 %d颗）\n', c.N_clusters, c.N_sat);
fprintf('================================================\n\n');

[app, root] = stk_connect();
try
    [scenario, sats, target_pts, cov_area] = stk_build_scenario(root, cfg);
    cov_results    = stk_run_coverage(root, scenario, sats, cov_area, cfg);
    access_results = stk_run_access(root, scenario, sats, target_pts, cfg);
    chain_results  = stk_run_chain(root, scenario, sats, cov_area, cfg);

%% 链路预算（可选）
if cfg.features.link_analysis
    fprintf('\n  [链路] 运行链路预算（STK CommSystem）...\n');
    leader_objs = stk_get_leader_objects(sats);
    link_results = stk_run_link(root, scenario, leader_objs, cfg);
else
    link_results = struct();
    fprintf('  [链路] 已跳过（features.link_analysis=false）\n');
end
    stk_export_results(cfg, cov_results, access_results, chain_results, root);
catch ME
    fprintf('\n!!! 仿真出错：%s\n    位置：%s 第%d行\n', ...
            ME.message, ME.stack(1).name, ME.stack(1).line);
    stk_cleanup(app, root, '', true);   % 出错时关闭但不保存
    rethrow(ME);
end

% 仿真成功：始终保存场景，按 cleanup 参数决定是否关闭 STK
stk_cleanup(app, root, string(out.output_dir), sk.cleanup);
end
