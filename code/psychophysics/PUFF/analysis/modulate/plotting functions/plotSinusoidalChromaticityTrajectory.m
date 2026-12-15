function figHandle = plotSinusoidalChromaticityTrajectory(modResult, visible, modContrast, nSteps)
% plotSinusoidalChromaticityTrajectory Plots the xy chromaticity trajectory
% across a sinusoidal contrast modulation on top of the CIE chromaticity
% diagram, marking the background (grey), max (red), and min (green).

    if nargin < 2 || isempty(visible)
        visible = 'on';
    end
    if nargin < 3 || isempty(modContrast)
        modContrast = 1.0;
    end
    if nargin < 4 || isempty(nSteps)
        nSteps = 120;
    end

    % Extract elements from modResult
    whichDirection = modResult.meta.whichDirection;
    wavelengthsNm = modResult.wavelengthsNm;
    positiveModulationSPD = modResult.positiveModulationSPD;
    negativeModulationSPD = modResult.negativeModulationSPD;
    backgroundSPD = modResult.backgroundSPD;
    contrastReceptorsBipolar = modResult.contrastReceptorsBipolar;
    whichReceptorsToTarget = modResult.meta.whichReceptorsToTarget;

    % Create figure
    photoContrast = contrastReceptorsBipolar(whichReceptorsToTarget(1)) * modContrast;
    figName = sprintf([modResult.meta.photoreceptors(1).species ' ' whichDirection ...
        ': chromaticity trajectory (contrast = %2.2f, mod contrast = %2.1f)'], ...
        photoContrast, modContrast);
    figHandle = figure('Visible', visible, 'Name', figName);

    % Start with the Matlab chromaticity diagram
    plotChromaticity;
    hold on

    % Load and spline the XYZ fundamentals
    load('T_xyz1931.mat', 'T_xyz1931', 'S_xyz1931');
    S = WlsToS(wavelengthsNm);
    T_xyz = SplineCmf(S_xyz1931, 683 * T_xyz1931, S);

    % Background, positive max, and negative min xy chromaticities (exact plotModResult formula)
    bg_photopicLuminanceCdM2_Y = T_xyz(2, :) * backgroundSPD;
    bg_chromaticity_xy     = (T_xyz(1:2, :) * backgroundSPD / sum(T_xyz * backgroundSPD));
    modPos_chromaticity_xy = (T_xyz(1:2, :) * modContrast * positiveModulationSPD / sum(T_xyz * modContrast * positiveModulationSPD));
    modNeg_chromaticity_xy = (T_xyz(1:2, :) * modContrast * negativeModulationSPD / sum(T_xyz * modContrast * negativeModulationSPD));

    % Step through a full sinusoidal contrast cycle and compute xy using the same formula
    theta = linspace(0, 2*pi, nSteps + 1);
    sinWave = sin(theta);
    traj_xy = nan(2, numel(theta));

    for idx = 1:numel(theta)
        w = sinWave(idx);
        if abs(w) < eps
            stepSPD = backgroundSPD;
        elseif w > 0
            stepSPD = modContrast * w * positiveModulationSPD;
        else
            stepSPD = modContrast * (-w) * negativeModulationSPD;
        end
        traj_xy(:, idx) = (T_xyz(1:2, :) * stepSPD / sum(T_xyz * stepSPD));
    end

    % Plot the sinusoidal trajectory on top of the chromaticity diagram
    hTraj = plot(traj_xy(1, :), traj_xy(2, :), '-', 'Color', [0.15 0.15 0.15], 'LineWidth', 1.75);

    % Plot the loci: Background = grey, Max = red, Min = green
    hBg  = plot(bg_chromaticity_xy(1), bg_chromaticity_xy(2), 'o', ...
        'MarkerEdgeColor', 'w', 'MarkerFaceColor', [0.5 0.5 0.5], 'LineWidth', 2, 'MarkerSize', 10);
    hMax = plot(modPos_chromaticity_xy(1), modPos_chromaticity_xy(2), 'o', ...
        'MarkerEdgeColor', 'w', 'MarkerFaceColor', 'r', 'LineWidth', 2, 'MarkerSize', 10);
    hMin = plot(modNeg_chromaticity_xy(1), modNeg_chromaticity_xy(2), 'o', ...
        'MarkerEdgeColor', 'w', 'MarkerFaceColor', 'g', 'LineWidth', 2, 'MarkerSize', 10);

    % Add text to give the xy chromaticity values
    text(bg_chromaticity_xy(1), bg_chromaticity_xy(2) + 0.1, sprintf('[%2.2f, %2.2f]', bg_chromaticity_xy(1:2)));

    % Labels
    xlabel('x chromaticity');
    ylabel('y chromaticity');
    title(sprintf('Luminance %2.1f cd/m^2', bg_photopicLuminanceCdM2_Y));
    legend([hTraj, hBg, hMax, hMin], {'Sinusoidal trajectory', 'Background', 'Max (+1)', 'Min (-1)'}, ...
        'Location', 'best');
    axis square
    hold off
end