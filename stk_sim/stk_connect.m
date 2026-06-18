function [app, root] = stk_connect()
% STK_CONNECT  连接或启动 STK 12 COM 服务器（STK 12.6 + MATLAB 2025a）
%
% 中文乱码解决方案：
%   STK 12 COM 接口在 Windows 上使用系统 ANSI 代码页（中文系统为 GBK/CP936）。
%   MATLAB 2025a 内部使用 UTF-8。两者之间传递中文字符串会产生乱码。
%   连接前通过 feature('DefaultCharacterSet') 将 MATLAB COM 编码设为系统代码页，
%   使编解码一致。
%   注意：即便如此，STK 地图渲染引擎本身对中文字体支持有限，
%         因此所有传给 STK 的对象名称（InstanceName）仍使用纯 ASCII，
%         中文描述仅写入 Description 字段（不在地图上渲染）。
%
% 输出：
%   app  — STK Application COM 对象
%   root — AgStkObjectRoot COM 对象

arguments
end

%% 设置 COM 字符集与 Windows 系统代码页一致
if ispc
    try
        cp = get_windows_codepage();
        feature('DefaultCharacterSet', cp); %#ok<FEOT>
    catch
        try
            feature('DefaultCharacterSet', 'GBK'); %#ok<FEOT>
        catch
        end
    end
end

PROGID = 'STK12.Application';

try
    app = actxGetRunningServer(PROGID);
    fprintf('  已附着到运行中的 STK 12 实例\n');
catch
    fprintf('  启动 STK 12...\n');
    try
        app = actxserver(PROGID);
    catch ME
        error('stk_connect:LaunchFailed', ...
              '无法启动 STK 12（ProgID: %s）。\n请确认 STK 12 已安装并已激活许可证。\n原始错误：%s', ...
              PROGID, ME.message);
    end
end

try
    root = app.Personality2;
catch
    error('stk_connect:RootFailed', ...
          '无法获取 AgStkObjectRoot（Personality2）。请确认 STK 12 COM 接口已正确注册。');
end

try
    app.Visible     = 1;
    app.UserControl = 1;  % 保持STK独立运行，cleanup=false时MATLAB退出后STK不自动关闭
catch
end

try
    root.UnitPreferences.Item('DateFormat').SetCurrentUnit('UTCG');
catch
end

try
    ver_result = root.ExecuteCommand('GetSTKVersion /');
    fprintf('  STK 12 连接成功（版本：%s）\n', strtrim(char(ver_result.Item(0))));
catch
    fprintf('  STK 12 连接成功\n');
end
end
