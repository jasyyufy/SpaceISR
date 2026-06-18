function stk_cleanup(app, root, output_dir, do_quit)
% STK_CLEANUP  保存场景，并根据 do_quit 决定是否关闭 STK
%
% 输入：
%   app      — STK Application COM 对象
%   root     — AgStkObjectRoot COM 对象
%   output_dir  — 场景保存目录（空字符串则不保存）
%   do_quit  — (可选) true=关闭STK，false=保留窗口，默认 true

arguments
    app     (1,1)
    root    (1,1)
    output_dir (1,1) string = ""
    do_quit (1,1) logical = true
end

%% 保存场景
if strlength(output_dir) > 0
    try
        sc_name = char(root.CurrentScenario.InstanceName);
        out_abs = char(java.io.File(char(output_dir)).getAbsolutePath());
        sc_dir  = fullfile(out_abs, sc_name);
        sc_file = fullfile(sc_dir, [sc_name '.sc']);
        if ~exist(out_abs, 'dir'), mkdir(out_abs); end
        if ~exist(sc_dir,  'dir'), mkdir(sc_dir);  end
        root.SaveScenarioAs(sc_file);
        fprintf('  STK 场景已保存：%s\n', sc_file);
    catch ME
        fprintf('  警告：场景保存失败：%s\n', ME.message);
    end
end

%% 根据 do_quit 决定是否关闭 STK
if do_quit
    try, root.CloseScenario(); fprintf('  STK 场景已关闭\n'); catch, end
    try, app.Quit();           fprintf('  STK 12 已退出\n');  catch, end
    try, delete(root); delete(app); catch, end
else
    fprintf('  STK 12 保持运行（cleanup=false），可在STK窗口中查看仿真结果\n');
    % 不 delete COM 对象，保持 STK 独立运行（UserControl=1 已设置）
end
end
