function plotAcquisition(acqResults)
 

 
figure(101);

hAxes = newplot();

bar(hAxes, acqResults.psRatio);%在指定的轴 hAxes 上绘制条形图，显示每个PRN编号的捕获比值 psRatio。

title (hAxes, 'Acquisition results');
xlabel(hAxes, 'PRN number (no bar - SV is not in the acquisition list)');
ylabel(hAxes, 'Acquisition psRatio');

oldAxis = axis(hAxes);%获取当前坐标轴的范围。
axis  (hAxes, [0, 63, 0, oldAxis(4)]);%设置新的坐标轴范围，确保X轴从0到63（假设最多有63个PRN编号），Y轴保持不变。
set   (hAxes, 'XMinorTick', 'on');
set   (hAxes, 'YGrid', 'on');

 

%acquiredSignals = acqResults.psRatio .* (acqResults.carrFreq > 0);
acquiredSignals = acqResults.psRatio .* (acqResults.biaozhi > 0);

hold(hAxes, 'on');
bar (hAxes, acquiredSignals, 'FaceColor', [0 0.8 0]);
hold(hAxes, 'off');

legend(hAxes, 'Not acquired signals', 'Acquired signals');
