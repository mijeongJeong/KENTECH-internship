%% Before the start
clc; clear; close all;

%% Interface

% 데이터 파일들이 저장된 경로를 변수로 지정
data_folder = 'G:\공유 드라이브\Battery Software Group (2025)\Members\정미정\원아테크 데이터';

% 데이터 파일 경로에서 디렉토리 추출
splitPath = split(data_folder, filesep);

% 최종 경로가 위치의 순서를 찾아서 반환
index = find(strcmp('원아테크 데이터', splitPath), 1);

% splitPath의 {N번째} 행에 "Parsing data"라는 문자열을 반환
splitPath{index} = 'Parsing data';

% "Parsing data"가 저장될 경로를 변수로 지정 
save_path = strjoin(splitPath, filesep);

% 저장될 경로에 디렉토리가 없을 시, 생성
if ~exist(save_path, 'dir')
    mkdir(save_path)
end

%% C-rate

% 1C 전류 설정 [A]
%I_1C = 0.0055418; % CHC (14Pi)
%I_1C = 0.0061575; % AHC (14Pi)
I_1C = 0.00319; % FC (14-12Pi)

% 헤드라인 갯수
n_hd = 11;

% 플롯할 Figure의 갯수
sample_plot = 1;

%% Engine

% 데이터 폴더 내의 해당하는 확장자를 변수로 지정
slash = filesep;
files = dir(fullfile(data_folder, '*.txt'));

for i = 1:length(files)
    fullpath_now = [char(data_folder)  slash  files(i).name]; % 폴더 내의 i번째 파일에 대한 경로
    data_now = readtable(fullpath_now,'FileType','text', ...
        'NumHeaderLines',n_hd,'ReadVariableNames', 0); % 데이터 로딩


    % 각 열이 표현하는 파라미터 (뉴웨어)
        data1.I = data_now.Var7; % 전류 [mA]
        data1.V = data_now.Var8; % 전압 [V]
        data1.t2 = data_now.Var2; % 총 시험시간
        data1.t1 = data_now.Var6; % 단계시간
        data1.stepcycle = data_now.Var5; % step
        data1.cycle= data_now.Var3; % cycle
        % data1.T = data_now.Var13; % 온도

     % 날짜 시간
     if isduration(data1.t2(1))
        data1.t = seconds(data1.t2);
     else
        data1.t = data1.t2;
     end

     % 전류의 세기 (절댓값)
     data1.I_abs = abs(data1.I);

     % 전류 방향 설정
     data1.type = char(zeros([length(data1.t),1]));
     data1.type(data1.I>0) = 'C';
     data1.type(data1.I==0) = 'R';
     data1.type(data1.I<0) = 'D';

     % 단계 설정
     data1_length = length(data1.t);
     data1.step = zeros(data1_length,1);
     m = 1;
     data1.step(1) = m;
        for j = 2:data1_length
            if data1.type(j) ~= data1.type(j-1)
                m = m+1;
            end
            data1.step(j) = m;
        end

     % 오류 확인 (어떤 단계에 두 개 이상의 유형이 있는 경우)
     vec_step = unique(data1.step);
     num_step = length(vec_step);
     for i_step = 1:num_step
          type_in_step = unique(data1.type(data1.step == vec_step(i_step)));
          
          if size(type_in_step,1) ~=1 || size(type_in_step,2) ~=1
              disp('ERROR: step assignment is not unique for a step')
              return
          end
     end

    % 선택된 샘플에 대한 플롯
    if any(ismember(sample_plot,i))
        figure
        title(strjoin(strsplit(files(i).name,'_'),' '))
        hold on
        plot(data1.t/3600,data1.V,'-')
        xlabel('Time (hours)')
        ylabel('Voltage (V)')

        yyaxis right
        plot(data1.t/3600,data1.I/I_1C,'-')
        yyaxis right
        ylabel('Current (C)')
    end

    % 구조체(Struct) 만들기 (출력 포맷으로)
    data_line = struct('V',zeros(1,1),'I',zeros(1,1),'t',zeros(1,1),'indx',zeros(1,1),'type',char('R'),...
    'steptime',zeros(1,1),'T',zeros(1,1),'cycle',0,'stepcycle',0);
    data = repmat(data_line,num_step,1);

    % 구조체(Struct)에 데이터 채우기
       n = 1;
    for i_step = 1:num_step

        range = find(data1.step == vec_step(i_step));
        data(i_step).V = data1.V(range);
        data(i_step).I = data1.I(range);
        data(i_step).t = data1.t(range);
        data(i_step).indx = range;
        data(i_step).type = data1.type(range(1));
        data(i_step).steptime = data1.t1(range);
        %data(i_step).T = data1.T(range);
        data(i_step).cycle = data1.cycle(range(1));
        data(i_step).stepcycle = data1.stepcycle(range(1));

        % 진행 상태 표시
            if i_step> num_step/10*n
                 fprintf('%6.1f%%\n', round(i_step/num_step*100));
                 n = n+1;
            end
    end

    % 출력된 데이터를 저장
  
    save_fullpath = fullfile(save_path, [files(i).name(1:end-4), '_wonAtech.mat']);
    save(save_fullpath,'data');

end