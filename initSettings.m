function settings = initSettings()
%% Processing settings ====================================================
settings.signalTypeList      ={'BeiDou-B1', 'BeiDou-B3','BeiDou-B2AD','QZSS_L5','GPS_L5'}; 
settings.signalType          = 2;
settings.acqSatelliteList   = 2;
 settings.ifjson            = 0;%是否使用json文件
 settings.msToProcess        =900;        %[ms]
 
 settings.numberOfChannels   =6;%(卫星数目)
 
 
 settings.IF                 = 0e6; 
 switch settings.signalType
     case 1
     settings.samplingFreq            = 250e6;     %[Hz]
     settings.codeLength              = 2046;
     settings.codeFreqBasis           = 2*1.023e6;      %[Hz]
     settings.acqThreshold            = 3.5;
     settings.dllCorrelatorSpacing    = 0.2;     %[chips]早迟鉴相器间隔  b1i: 0.2   b3i: 0.3
     settings.pllNoiseBandwidth       = 30;      %[Hz]  b1i: 30   b3i: 20     
     settings.fileName                =  'E:\20250808吕东航测FPGA信号捕获跟踪情况\RF0_Fs_250000000_Hz_Freq_1600000000_Hz_Gain_27_dBm_20250808175506_00000000_00000000000000000000_data.bin';
%      settings.fileName                =  'E:\QY\01.Code\01.sourcecode\04.SafetyIsolation\QY_801_4\temp\B1I2.bin';
        
     case 2
     settings.samplingFreq            = 250e6;    %[Hz]
     settings.codeLength              = 10230;
     settings.codeFreqBasis           = 10.23e6; %[Hz]
     settings.acqThreshold            = 3.5;
     settings.dllCorrelatorSpacing    = 0.3;     %[chips]早迟鉴相器间隔  b1i: 0.2   b3i: 0.3
     settings.pllNoiseBandwidth       = 20;      %[Hz]  b1i: 30   b3i: 20     
%      settings.fileName                =  'E:\00.250417西安厂区采集\复数采集\定向基带复数\BDS\11_M10_Fs_250000000_Hz_Freq_1268520000_Hz_Gain_27_dBm_20250417113352_data.bin';
     settings.fileName                =  'E:\20250808吕东航测FPGA信号捕获跟踪情况\RF0_Fs_250000000_Hz_Freq_1600000000_Hz_Gain_27_dBm_20250808211037_00000000_00000000000000000000_data.bin';
     settings.jsonName                = "E:\QY\01.Code\01.sourcecode\00.Common\SDR\BDS_Receiver\BDS_Receiver\TrackResults\B3I.json";
     case {3,4,5}
     settings.samplingFreq            = 250e6;    %[Hz]
     settings.codeLength              = 10230;
     settings.codeFreqBasis           = 10.23e6; %[Hz]
     settings.acqThreshold            =3.5;
     settings.dllCorrelatorSpacing    = 0.3;     %[chips]早迟鉴相器间隔  b1i: 0.2   b3i: 0.3
     settings.pllNoiseBandwidth       = 20;      %[Hz]  b1i: 30   b3i: 20     
     %settings.fileName                =  'E:\全向天线采集250417\1_Fs_250000000_Hz_Freq_1176450000_Hz_Gain_27_dBm_20250417145731_data.bin';
     settings.fileName                =  'D:\20250402-QZ\QZSS1_2_1176450000_iq.bin';
 end

 skipNumberOfMs=0;%修改该变量控制数据起始的ms位置
 % 是否是IQ数据
settings.zeroIF              = 1;  %0->不    1->yes
 
 samplesPerCode = round(settings.samplingFreq / ...
                         settings.codeFreqBasis * settings.codeLength);
 settings.skipNumberOfBytes     = skipNumberOfMs*samplesPerCode*2;

settings.searchStartOffset =0;%从500ms后开始用数据2000
%% Raw signal file name and other parameter ==============================
settings.dataType           = 'int16';
settings.TOfReadin=0.001;
%% Acquisition settings ===================================================
 
settings.skipAcquisition     = 0;
 
settings.acqSearchBand       = 10;           %[kHz]
 
 % b1i: 3.5  b3i: 10
 
settings.pathSelect          = 1;

% 含义：这个设置决定了在捕获或跟踪过程中是否使用载波辅助（Carrier Assistance）技术。
% 值为0：表示不使用载波辅助。这意味着捕获和跟踪过程将完全依赖于码环（Code Loop）进行，而不会利用任何额外的载波信息来提高精度或加速收敛。
% 值为1：表示使用载波辅助。当启用此功能时，接收机可以在捕获或跟踪过程中利用载波信息来帮助锁定信号，这可以提高同步速度和精度，特别是在弱信号条件下。
settings.useCarrAssist       = 0;
% 较长的积分时间可以提高信噪比（SNR），但同时也增加了计算复杂度和处理延迟；较短的积分时间则相反，适合快速变化的动态环境。
settings.integralTime        = 1; 
%% Tracking loops settings ================================================
settings.skipTracking            = 0;
 
settings.dllDampingRatio         = 0.707;   %settings.dllDampingRatio
settings.dllNoiseBandwidth       = 15;       %[Hz]环路滤波器的噪声带宽

 
settings.pllDampingRatio         = 0.707;


%% Plot settings ========================================================== 

settings.plotTracking       = 1;            % 0 - Off
                                            % 1 - On
%% Constants ==============================================================
settings.c                           = 299792458;              % The speed of light, [m/s]
settings.startOffset_MEO             = 71.809;             %[ms] Initial sign. travel time
settings.startOffset_GEO_IGSO        = 119.369;       %[ms] Initial sign. travel time

settings.acqSatelliteList1=[];
settings.acqSatelliteList2=[];
settings.acqSatelliteList3=[];
settings.acqSatelliteList4=[];
settings.acqSatelliteList5=[];
settings.acqSatelliteList6=[];
