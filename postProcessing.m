clc; clear;                                                         
close all;

settings = initSettings();
disp ('Starting processing...');
[fid, message] = fopen(settings.fileName, 'rb');
addpath include;
%If success, then process the data
if (fid > 0)
%% Acquisition ===========================捕获=================================
%     Do acquisition if it is not disabled in settings or if the variable acqResults does not exist.
    if ((settings.skipAcquisition == 0))% || ~exist('acqResults', 'var'))       
        %--- Do the acquisition -------------------------------------------
        disp ('Acquiring satellites...');
%         set(app.Lamp_aquisition,'color',[0,1,0]);
        switch(settings.signalType)
            case 1
            [acqResults] = acquisition(fid,settings);
            
            case 2
            [acqResults] = acquisition2(fid,settings);
            case {3,4,5}
            [acqResults] = acquisition3(fid,settings);
        end
        save acqResults.mat   acqResults
        plotAcquisition(acqResults);
%         set(app.Lamp_aquisition,'color',[0,0,1]);
        
        % load acqResults.mat acqResults
        
    end
%% Initialize channels and prepare for the run ==========通道分配==================
    % Start further processing only if a GNSS signal was acquired (the
    % field FREQUENCY will be set to 0 for all not acquired signals)
    if (any(acqResults.biaozhi))
        switch(settings.signalType)
            case 1
            channel = preRun(acqResults, settings);
            case 2
            channel = preRun2(acqResults, settings);
            case {3,4,5}
            channel = preRun3(acqResults, settings);
        end
        showChannelStatus(channel, settings);
    else
        % No satellites to track, exit
        disp('No GNSS signals detected, signal processing finished.');
        trackResults = [];
        return;
    end
%% Track the signal ========================跟踪===============================
 if ((settings.skipTracking == 0))% || ~exist('trackResults', 'var'))   
    startTime = now;
    disp (['   Tracking started at ', datestr(startTime)]);
%     set(app.Lamp_tracking,'color',[0,1,0]);
% Process all channels for given data block
    switch settings.ifjson
        case 0
        [trackResults, channel] = tracking(channel, settings);
         trackResults = CatStructFields(channel,trackResults,'codePhase','codePhase0');
        case 1
        jsonText = fileread(settings.jsonName);
        trackResults = jsondecode(jsonText);
    end
%     set(app.Lamp_tracking,'color',[0,0,1]);
    disp(['   Tracking is over (elapsed time ', ...
    datestr(now - startTime, 13), ')'])     
    % Auto save the acquisition & tracking results to a file to allow
    % running the positioning solution afterwards.
    disp('   Saving Acq & Tracking results to file "trackingResults.mat"')
    save trackResults.mat   trackResults                 
    if settings.plotTracking
        plotTracking(1:length(channel), trackResults, settings);
    end
    %% ========================save results as document========================
    % 得到信号类型（string格式）
    signalType=char(settings.signalTypeList(settings.signalType));           
    % 卫星号
    str1 = datestr(now);
    str11 = datevec(now);
    %取当前的年月日
    str2 = str1(1:find(str1==' ')-1);
    str33 = strrep(str2,'-','_');%替换掉里面的-
    str3 = strcat(str33,'_',num2str(str11(4)),num2str(str11(5)));
    ss=mkdir('基带结果',[signalType,'_',str3]);

    %*********创建成功***********************************
    if ss
       strL = ['基带结果\',[signalType,'_',str3]];
       save([strL,'\trackResults.mat'],'trackResults');
       save([strL,'\channel.mat'],'channel');
       save([strL,'\settings.mat'],'settings');
       save([strL,'\acqResults.mat'],'acqResults');
    end
%     settings.startT=1000;
%     if settings.msToProcess<settings.startT
%         error('计算信噪比时数据长度应大于1000！')
%     end
 end
 
end
 