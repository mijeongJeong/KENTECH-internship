%% 저장 경로 설정
clc;clear;close all;

%RPT data load
original_mat_path ="G:\공유 드라이브\Battery Software Group (2025)\Members\정미정\Parsing data\250613 RPT-Aging_127.0.0.1-BTS85-82-3-3-164 (2).mat";
load(original_mat_path);

% 데이터 파일들이 저장된 경로를 변수로 지정
data_folder = "G:\공유 드라이브\Battery Software Group (2025)\Members\정미정\데이터";

% 데이터 파일 경로에서 디렉토리 추출
splitPath = split(data_folder, filesep);

% 최종 경로가 위치의 순서를 찾아서 반환
index = find(strcmp('데이터', splitPath), 1);

% splitPath의 {N번째} 행에 "Cycle graph plot"라는 문자열을 반환
splitPath{index} ='Cycle graph plot';

% "Parsing data"가 저장될 경로를 변수로 지정 
save_path = strjoin(splitPath, filesep);

% 저장될 경로에 디렉토리가 없을 시, 생성
if ~exist(save_path, 'dir')
    mkdir(save_path)
end

% 그래프 이름을 파일 이름으로 저장 
[~,base_filename,~]= fileparts(original_mat_path);

%% Aging 분리하기
% R-C-R-D 패턴이 8번 연속된 이후에도 계속 반복되는 경우 aging으로 판단
% 반복 패턴 정의
pattern= {'R','C','R','D'};
% 패턴 길이 = 4
pattern_len = length(pattern);
% 최소 반복 횟수 = 8
min_required_repeats = 8;
% data에서 type 필드만 모두 추출해 array로 저장
all_types = {data.type};
% 전체 step 수 계산 
data_len= length(all_types);
% 반복 시작할 index 1로 시작
i=1;
% aging 구간이 시작되는 index를 저장할 변수, NaN으로 설정
aging_start_index =NaN;

% 마지막 완전한 패턴까지 탐색 가능하도록 반복문 범위 설정
while i <=(data_len - pattern_len +1)
    % R-C-R-D 패턴이 몇번 연속으로 나타났는지 저장할 변수
    repeat_count = 0;
    current_idx = i;
    % 4개의 type이 존재할 수 있을 때만 반복
    while (current_idx + pattern_len -1)<= data_len
        % 4개의 type을 잘라서 t_seq에 저장 
        t_seq= all_types(current_idx : current_idx + pattern_len -1);
        % 잘라낸 4개 type이 pattern과 일치하는지 확인
        if isequal(t_seq,pattern)
            % 일치하면 반복 수 1 증가
            repeat_count= repeat_count + 1;
            % 다음 패턴을 검사할 위치 (4칸 이동)
            current_idx = current_idx + pattern_len;
        else
            % 패턴이 일치하지 않으면 반복 종료
            break;
        end
    end
         % 반복 횟수가 최소 8번 이상이면 내용 실행
         if repeat_count >= min_required_repeats
             % 패턴 반복이 시작된 위치를 저장 
             aging_start_index = i;
             % 마지막으로 성공한 R-C-R-D 패턴의 끝 step index 저장
             aging_end_index = current_idx -1 ;
             break;
             % 반복 부족 시 다음 index로 이동해서 다시 탐색 
         else
             i = i+1;
         end
 end
%% 유효한 시작점과 끝점이 발견되었는지 확인
% 마지막으로 반복된 R-C-R-D 패턴의 마지막 step index를 저장

    if ~isnan(aging_start_index) && ~isnan(aging_end_index)
        % 해당 구간의 step만 잘라서 data_aging이라는 새로운 struct 저장
        data_aging = data(aging_start_index:aging_end_index);
    else
        % 조건 불만족 시 경고 출력
        warning('aging 구간을 찾을 수 없습니다.')
        data_aging = struct.empty;
    end

%% aging_용량 구하기

% data_aging에서 'D'인 것만 반환
find_discharge =strcmp({data_aging.type},'D');
% 'D'인 step만 추출해서 새로운 aging_D_only로 생성 
aging_D_only = data_aging(find_discharge);

% aging_D_only의 모든 step에 대해 반복
for i = 1:length(aging_D_only)
    I= abs(aging_D_only(i).I)*1000;
    t= seconds(aging_D_only(i).steptime)/3600;
   % 적산하여 용량 계산
    Q_mAh= trapz(t,I);
   % 계산된 mAh 값을 해당 struct에 새로운 필드로 저장
    aging_D_only(i).mAh = Q_mAh;
end

%% 그래프 그리기 

mAh_list = [aging_D_only.mAh];
plot(1:length(aging_D_only),mAh_list ,'o','MarkerFaceColor', 'r','MarkerEdgeColor','r');
xlabel('Cycle Number','FontSize',14);
ylabel('Capacity(mAh)','FontSize',14);
title(['Cycle graph for',base_filename],'FontSize',14);

%% 저장하기
mat_save_path = fullfile(save_path,[char(base_filename),'.mat']);
png_save_path = fullfile(save_path,[char(base_filename),'.png']);
save(mat_save_path);
saveas(gcf,png_save_path);

