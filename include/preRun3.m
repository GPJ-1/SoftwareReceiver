function [channel] = preRun3(acqResults, settings)
 
channel                 = [];   
channel.PRN             = 0;    
channel.acquiredFreq    = 0;    
channel.codePhase       = 0;    
channel.status          = '-';   
% load codes_L5I.mat codes_L5I;
% data = load('PN_BDS.mat');  % 返回的结构体名为 B2data（默认与文件名相同）
if settings.signalType == 3
     data = load('PN_BDS.mat'); 
 elseif settings.signalType == 4
     data = load('QZSS_L5_XI.mat'); 

 elseif settings.signalType == 5
     data = load('codes_L5I.mat'); 
 end
switch settings.signalType
    case 3
        B2ad = data.PN_BDS.B2ad;    % 层级：B2data �? PN_BDS �? B2ap
        PN_=B2ad;
        clear B2ad;
    case 4
         codes_QZSS_L5_XI = data.QZSS_L5_XI;    % 层级：B2data �? PN_BDS �? B2ap
         PN_=codes_QZSS_L5_XI;
         clear QZSS_L5_XI;
     
    case 5
         codes_L5I = data.codes_L5I;   % 层级：B2data �? PN_BDS �? B2ap
         PN_=codes_L5I;
         clear codes_L5I;
      
 end 
channel = repmat(channel, 1, sum(acqResults.biaozhi > 0)); 

 %将比值从大到小排序，PRN按照比�?�大小降�?
[junk, PRNindexes]          = sort(acqResults.psRatio, 2, 'descend');

 
for ii = 1:sum(acqResults.biaozhi > 0) 
    channel(ii).PRN          = PRNindexes(ii);
    
    channel(ii).acquiredFreq = acqResults.carrFreq(PRNindexes(ii));
    channel(ii).codePhase    = acqResults.codePhase(PRNindexes(ii));
    channel(ii).text=sprintf('Beidou-%02d-AreaB1',channel(ii).PRN);
    channel(ii).PN=PN_(channel(ii).PRN,:);

    
    channel(ii).status       = 'T';
end
