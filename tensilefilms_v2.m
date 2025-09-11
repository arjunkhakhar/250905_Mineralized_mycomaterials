% Olivia Pear
% Tensile test code for Mycelia Mats/Films 
% Last updated: 9-10-2025


%% General Info
%this code is used to convert raw data output from Texture analyzer
% raw data format is 4 columns per sample - Force, Distance, Time, Status
% formatted data will output excel of 3 sheets
% sheet 1 is stress-strain values for each sample
% sheet 2 is analyzed data (modulus, ultimate stress, toughness)
% sheet 3 reports averages and standard deviations for samples in sheet 2

%% INSTRUCTIONS FOR USE

% 1. Remove initial indexing column when copying Raw Data from Exponent software to excel
    %ignore if starting from excel file
% 2. Import data as output type: Cell array, including header rows
% 3. Rename imported raw data as 'Tensile' 
% 4. Import single column of average sample thickness as output type: Table 
% 5. Rename thickness data as 'thickness'
% 5. Young's modulus is currently calculated by linear fit between 0.5-2.5 % strain 


% entire first row of the cellarray, that cellarray row is
% all the samples and their replicates eg (Name_#)
w = warning ('off','all');
row_one = Tensile(1,:);
sample_name = '';
sample_names = [];
sample_replicates = [];

array_index = 0;
replicate_count = 0;
cols_per_replicate = 4;

disp('Started Building Headers...')
for i = row_one    
    name_expression = '(.*)_';
    tmp_sample_name = regexp(string(i),name_expression,'match');
    

    if sample_name ~= tmp_sample_name
        replicate_count = 0;
        array_index = array_index + 1;
        sample_name = tmp_sample_name;
        sample_names = [sample_names, tmp_sample_name];
    end
    
    replicate_count = replicate_count + 1;
    sample_replicates(array_index) = replicate_count/cols_per_replicate;
end

corrected_sample_names = [];
for i = 1:length(sample_names)
    for j = 1:sample_replicates(i)
        corrected_sample_names = [corrected_sample_names, strcat(sample_names(i),'_',num2str(j))];
    end
end
disp('Completed Building Headers...')

%%Geometries
% area = L*W*D; W = 5mm, D = thickness of sample [mm]
total_replicates = sum(sample_replicates);
raw_data_index = 1;
area = (5)*(thickness{:, 1})/(10^6); % [m^2]
gage_length = 15; %mm
force_index = 1;
distance_index = 2;
increment = 4;
sz = 1;


% create cell array for corrected data
corrected_stress_strain_cell_array = cell(length(Tensile(:,1)), total_replicates*2);

%create cell array for all replicates
all_replicates_summary_cell_array = cell(total_replicates, 4);

% store summary data per sample in order to average
% total_replicates
disp('Starting Shifting and Correcting Data...')
strain_noise = [];
for i = 1:total_replicates
    strain_linear = [];
    stress_linear = [];
    raw_distance = Tensile(:,distance_index);
    raw_force = Tensile(:,force_index);
    distance = [];
    force = [];
    % remove strings from data
    for j = 1:length(raw_distance)
        % only use numbers for distance and force arrays
        if isnumeric(raw_distance{j})
            distance = [distance;raw_distance{j}];
            force = [force;raw_force{j}];
        end
    end

    %convert to strain[mm/mm] and stress[Pa]
    strain = distance/gage_length;  
    stress = force*9.8/(1000*area(i)); %i is replicate index
 
    corrected_strain = [];
    corrected_stress = [];
    % correct data
    
    %% Raw Data Adjustment for slight tension or compression upon sample loading
    %if negative - need to find strain where stress = 0 and subtract this
    %strain value from all strains in column
    initial_stress = stress(1);
    % 
    if initial_stress < -1
        y_zero_idx = find(stress==0,1); % get first index where y is zero
        x_zero_value = mean(strain(y_zero_idx)); % get 
        % initial_strain = x_zero_value*100;
        % strain_noise = [strain_noise; initial_strain];
        strain = strain - x_zero_value; % new origin point
    end
    if initial_stress > 1
        strain_linear_tmp = [];
        stress_linear_tmp = [];
        x_zero_idx = find(strain==0,1);
        mean_stress_at_zero_strain = mean(stress(x_zero_idx));
        for j = 1:length(strain)
            if strain(j) >= 0.0 && strain(j) <= 0.0025
                strain_linear_tmp = [strain_linear_tmp;strain(j)];
                stress_linear_tmp = [stress_linear_tmp;stress(j)];
            end
        end
        % Extract the x and y values for the linear portion   
        % strain_linear = corrected_strain(linear_start:linear_end);
        % stress_linear = corrected_stress(linear_start:linear_end);
        % Perform linear regression
        coefficients = polyfit(strain_linear_tmp, stress_linear_tmp, 1); % Fit a first-degree polynomial (line)
        slope = coefficients(1); % Extract the slope
        strain = strain + mean_stress_at_zero_strain/slope;
        % initial_strain = mean_stress_at_zero_strain/slope*100;
        % strain_noise = [strain_noise; initial_strain];
        % grab initial value of strain, then decrement by 0.1 to 0, create
        % a cell array of those values
        new_initial_strain = strain(1);
        while new_initial_strain > 0
            new_initial_strain = new_initial_strain - 0.0001;
            strain = [new_initial_strain; strain];
            stress = [new_initial_strain * slope; stress];
        end
        % create an array of stress values that are generated based on those x values 
        
        % strain = [0;strain];
        % stress = [0;stress];
    end
   
   
    for j = 1:length(stress)
        max_index = find(stress==max(stress));
        if stress(j) >=0 & j <= max_index % dicates what x and y data we are going to plot
            corrected_strain = [corrected_strain;strain(j)];
            corrected_stress = [corrected_stress;stress(j)];
        end
    end
    
    odds = 2*i-1;
    evens = 2*i;

    ultimate_stress = max(corrected_stress);
    toughness = trapz(corrected_strain, corrected_stress);
    
   %% Young's modulus - linear fit

    for j = 1:length(corrected_strain)
        if corrected_strain(j) >= 0.005 && corrected_strain(j) <= 0.025
            strain_linear = [strain_linear;corrected_strain(j)];
            stress_linear = [stress_linear;corrected_stress(j)];
        end
    end
    % Extract the x and y values for the linear portion   
    % strain_linear = corrected_strain(linear_start:linear_end);
    % stress_linear = corrected_stress(linear_start:linear_end);
    % Perform linear regression
    coefficients = polyfit(strain_linear, stress_linear, 1); % Fit a first-degree polynomial (line)
    slope = coefficients(1); % Extract the slope


    all_replicates_summary_cell_array{i,1} = corrected_sample_names(i);
    all_replicates_summary_cell_array{i,2} = slope; 
    all_replicates_summary_cell_array{i,3} = ultimate_stress;
    all_replicates_summary_cell_array{i,4} = toughness;
     
    
    %set all data in cell array
    corrected_stress_strain_cell_array(3:length(corrected_stress)+2,evens) = num2cell(corrected_stress);
    corrected_stress_strain_cell_array(1,evens) = cellstr(corrected_sample_names(i));
    corrected_stress_strain_cell_array(2,evens) = cellstr('Stress (Pa)');

    corrected_stress_strain_cell_array(3:length(corrected_strain)+2,odds) = num2cell(corrected_strain*100);
    corrected_stress_strain_cell_array(1,odds) = cellstr(corrected_sample_names(i));
    corrected_stress_strain_cell_array(2,odds) = cellstr('Strain (%)');
    
 
    % 
    % scatter(corrected_strain*100, corrected_stress)
    % hold on
    % xlabel('Strain (%)')
    % ylabel('Stress (Pa)')
    % legend(corrected_sample_names)

    distance_index = distance_index + increment;
    force_index = force_index + increment;
end
disp('Completed Shifting and Correcting Data...')

%convert cellarray to table
all_replicates_summary_table = cell2table(all_replicates_summary_cell_array, "VariableNames",["Sample Name","Young's Modulus (Pa)", "Ultimate Tensile Strength (Pa)","Toughness (J/m.^3)"]);

% find averages
avg_std_cell_array = cell(length(sample_names), 7);
disp('Calculating Summary Data...')
for i = 1:length(sample_names)
    mod_array = [];
    uts_array = [];
    tough_array = [];
    avg_std_cell_array{i,1} = sample_names(i);
    for j = 1:length(all_replicates_summary_cell_array(:,1))
        if contains(all_replicates_summary_cell_array{j, 1}, sample_names(i))
            mod_array = [mod_array; all_replicates_summary_cell_array{j, 2}];
            uts_array = [uts_array; all_replicates_summary_cell_array{j, 3}];
            tough_array = [tough_array; all_replicates_summary_cell_array{j, 4}];
            
        end
    end
    avg_std_cell_array{i,2} = mean(mod_array);
    avg_std_cell_array{i,3} = mean(uts_array);
    avg_std_cell_array{i,4} = mean(tough_array);
    avg_std_cell_array{i,5} = std(mod_array);
    avg_std_cell_array{i,6} = std(uts_array);
    avg_std_cell_array{i,7} = std(tough_array);
end
disp('Completed Summary Data Calcs...')

disp('Building Summary Data File...')
avg_std_summary_table = cell2table( ...
    avg_std_cell_array, ...
    "VariableNames", ...
    [ ...
        "Sample Name", ...
        "Average Young's Modulus (Pa)", ...
        "Average Ultimate Tensile Strength (Pa)", ...
        "Average Toughness (J/m.^3)", ...
        "StDev Young's Modulus (Pa)" ...
        "StDev Ultimate Tensile Strength (Pa)", ...
        "StDev Toughness (J/m.^3)", ...
    ] ...
);

% Specify the file name and export as csv

filename = "Summary_table_"+string(datetime('now','Format','yyyy-MM-dd_HH_mm_ss'))+".xlsx";
writecell(corrected_stress_strain_cell_array,filename,'Sheet','Stress-Strain');
writetable(all_replicates_summary_table,filename,'Sheet','Analyzed Data','WriteVariableNames',true);
writetable(avg_std_summary_table,filename,'Sheet','Statistics','WriteVariableNames',true);
disp('Created Summary Data File...')
disp(filename)
