% ==========================================================
% Thermal Fit Material Comparison Model
% Comparing Aluminum and Steel Shaft-Housing Combinations
% ==========================================================



% 1. Create base dataset
materials = table( ...
    ["Aluminum / Steel"; "Steel / Aluminum"; "Steel / Steel"], ...
    [23.6; 12; 12] * 1e-6, ...
    [12; 23.6; 12] * 1e-6, ...
    'VariableNames', {'Material_Pair', 'Shaft_CTE', 'Housing_CTE'});

% Material_Pair lists shaft material first, then housing material.
% CTE is the thermal expansion coefficient, in 1/C.
% Aluminum values represent 6061; steel uses a general estimate.

% ----------------------------------------------------------
% 2. Define geometry and temperature range
% ----------------------------------------------------------
start_temp = 20;                 % C
temperature = (20:100)';          % C
shaft_diameter = 20.000;         % mm
initial_clearance = 10;          % micrometers, diametral
part_tolerance = 2;              % +/- micrometers on EACH diameter

bore_diameter = shaft_diameter + initial_clearance / 1000;
tolerance_mm = part_tolerance / 1000;
temp_change = temperature - start_temp;

% Both parts are at the same temperature and expand freely.
% Expansion coefficients are constant over this temperature range.

% ----------------------------------------------------------
% 3. Calculate nominal clearance and tolerance limits
% ----------------------------------------------------------
clearance = zeros(length(temperature), height(materials));
minimum_clearance = clearance;
maximum_clearance = clearance;
zero_clearance_temp = NaN(height(materials), 1);

for i = 1:height(materials)
    shaft_expansion = 1 + materials.Shaft_CTE(i) * temp_change;
    bore_expansion = 1 + materials.Housing_CTE(i) * temp_change;

    % Clearance = bore diameter - shaft diameter. Convert mm to micrometers.
    clearance(:, i) = 1000 * (bore_diameter * bore_expansion ...
        - shaft_diameter * shaft_expansion);

    % Minimum clearance: smallest bore and largest shaft
    minimum_clearance(:, i) = 1000 * ( ...
        (bore_diameter - tolerance_mm) * bore_expansion ...
        - (shaft_diameter + tolerance_mm) * shaft_expansion);

    % Maximum clearance: largest bore and smallest shaft
    maximum_clearance(:, i) = 1000 * ( ...
        (bore_diameter + tolerance_mm) * bore_expansion ...
        - (shaft_diameter - tolerance_mm) * shaft_expansion);

    % Solve for the temperature where nominal clearance becomes zero
    clearance_slope = bore_diameter * materials.Housing_CTE(i) ...
        - shaft_diameter * materials.Shaft_CTE(i);

    if clearance_slope ~= 0
        crossing_temp = start_temp ...
            - (bore_diameter - shaft_diameter) / clearance_slope;
        if crossing_temp >= min(temperature) && crossing_temp <= max(temperature)
            zero_clearance_temp(i) = crossing_temp;
        end
    end
end

% ----------------------------------------------------------
% 4. Print results
% ----------------------------------------------------------
results_base = table(materials.Material_Pair, clearance(1, :)', ...
    clearance(end, :)', minimum_clearance(end, :)', zero_clearance_temp, ...
    'VariableNames', {'Material_Pair', 'Start_Clearance_um', ...
    'End_Clearance_um', 'Minimum_End_Clearance_um', 'Zero_Clearance_Temp_C'});

disp('=== Thermal Fit Results ===');
disp(results_base);

% NaN means there is no nominal zero-clearance point within 20-100 C.
% Negative clearance means predicted interference, not a measured failure.

% ----------------------------------------------------------
% 5. Plot material comparison
% ----------------------------------------------------------
figure(1);
plot(temperature, clearance, 'LineWidth', 1.5);
yline(0, 'k--');
xlabel('Temperature (C)');
ylabel('Diametral Clearance (micrometers)');
title('Effect of Material Choice on Thermal Clearance');
legend(materials.Material_Pair, 'Location', 'best');
grid on;

% ----------------------------------------------------------
% 6. Plot tolerance range for aluminum shaft / steel housing
% ----------------------------------------------------------
figure(2);
fill([temperature; flipud(temperature)], ...
    [minimum_clearance(:, 1); flipud(maximum_clearance(:, 1))], ...
    [0.85 0.90 1], 'EdgeColor', 'none');
hold on;
plot(temperature, clearance(:, 1), 'b', 'LineWidth', 1.5);
yline(0, 'k--');
xlabel('Temperature (C)');
ylabel('Diametral Clearance (micrometers)');
title('Effect of Manufacturing Tolerances on Clearance');
legend('Tolerance Range', 'Nominal Clearance', 'Zero Clearance', ...
    'Location', 'best');
grid on;
hold off;

% ----------------------------------------------------------
% 7. Save results
% ----------------------------------------------------------
% Files are saved in the current MATLAB folder.
writetable(results_base, 'thermal_fit_results.csv');
exportgraphics(figure(1), 'thermal_fit_comparison.png', 'Resolution', 200);
exportgraphics(figure(2), 'thermal_fit_tolerances.png', 'Resolution', 200);

% This model does not calculate contact pressure or friction.
% Sources for thermal expansion coefficients:
% Aluminum 6061, 23.6e-6 /C (mean over 20-100 C):
% https://www.thyssenkrupp-materials.fr/_legacy/UCPthyssenkruppBAMXFrance/assets.files/product_pdf/8049_en.pdf
% Steel, 12e-6 /C (general engineering estimate):
% https://www.skf.com/ca/en/products/rolling-bearings/roller-bearings/carb-toroidal-roller-bearings/design-considerations


% ----------------------------------------------------------
% 8. Size initial clearance against a 5-micrometer requirement
% ----------------------------------------------------------
candidate_clearances = 5:40;
required_clearance = 5;
sizing_results = materials(:, 'Material_Pair');
sizing_results.Initial_Clearance_um = NaN(height(materials), 1);
sizing_results.Minimum_Operating_Clearance_um = NaN(height(materials), 1);

for i = 1:height(materials)
    shaft_scale = 1 + materials.Shaft_CTE(i) * temp_change;
    bore_scale = 1 + materials.Housing_CTE(i) * temp_change;
    for j = 1:length(candidate_clearances)
        test_bore = shaft_diameter + candidate_clearances(j) / 1000;
        worst_case = 1000 * ((test_bore - tolerance_mm) * bore_scale ...
            - (shaft_diameter + tolerance_mm) * shaft_scale);
        if min(worst_case) >= required_clearance
            sizing_results.Initial_Clearance_um(i) = candidate_clearances(j);
            sizing_results.Minimum_Operating_Clearance_um(i) = min(worst_case);
            break;
        end
    end
end

disp('=== Minimum Initial Clearance Results ===');
disp(sizing_results);
writetable(sizing_results, 'thermal_fit_sizing.csv');
