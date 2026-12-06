function make_plots(folder, v, tone, src, ber, sp)
% MAKE_PLOTS  Generate the six figures included in the project report.
%
% Inputs:
%   folder - Destination directory for the PNG files.
%   v      - Prepared speech and ideal reconstruction.
%   tone   - Below- and above-Nyquist cosine experiment.
%   src    - Quantization and source-coding results.
%   ber    - Simulated and theoretical BER values.
%   sp     - Selected recovered speech waveforms.
%
% Standard MATLAB graphics are used to create and export offscreen figures.

    % 1. Prepare the output folder and common plot colors

    if ~exist(folder, 'dir')
        mkdir(folder);
    end

    % Use the same colors to identify original, reconstructed and
    % channel-specific signals consistently across the report.
    ink = [.10 .19 .31];
    teal = [.00 .43 .45];
    rust = [.72 .27 .09];
    gray = [.38 .43 .48];
    pale = [.85 .88 .89];

    % 2. Plot the original band-limited speech waveform

    % Show the complete recording and its normalized amplitude versus time.
    f = new_figure(7.1, 1.9);
    ax = axes('Parent', f, 'Position', [.09 .27 .88 .65]);

    plot(ax, v.t, v.ref, 'Color', teal, 'LineWidth', .55);

    set(ax, 'YLim', [-1 1], 'XLim', [0, v.t(end)], 'YTick', [-.8 0 .8]);
    xlabel(ax, 'Time (s)');
    ylabel(ax, 'Amplitude');
    style_axes(ax);

    export_plot(f, folder, 'voice_record');

    % 3. Compare sampling below and above the Nyquist rate

    f = new_figure(7.1, 2.18);

    for j = 1:2

        % Place one sampling-rate experiment in each panel.
        ax = axes('Parent', f, 'Position', [.075+.50*(j-1), .27, .395, .57]);

        % Display only the first 8 ms so the individual periods,
        % reconstruction curve and sample locations are clearly visible.
        idx = tone.t <= .008;
        plot(ax, 1000*tone.t(idx), tone.x(idx), 'Color', ink, 'LineWidth', 1.8);

        hold(ax, 'on');
        plot(ax, 1000*tone.t(idx), tone.xr{j}(idx), '--', 'Color', rust, 'LineWidth', 1.35);

        take = tone.ts{j} <= .008;
        plot(ax, 1000*tone.ts{j}(take), tone.xs{j}(take), 'o', ...
            'LineStyle', 'none', 'MarkerSize', 4, 'Color', teal, 'MarkerFaceColor', 'white');

        % Match the two panels' axes for a direct visual comparison.
        title(ax, sprintf('%d Hz sampling', tone.fs(j)));
        xlabel(ax, 'Time (ms)');

        if j == 1
            ylabel(ax, 'Amplitude');
        end

        set(ax, 'XLim', [0, 8], 'YLim', [-1.2 1.2], 'XTick', 0:2:8, 'YTick', [-1 0 1]);
        style_axes(ax);
    end

    export_plot(f, folder, 'tone_sampling');

    % 4. Show the speech bandwidth and ideal reconstruction

    f = new_figure(7.1, 2.15);

    % Left panel: the cumulative spectrum shows the percentage of
    % original speech energy retained by the 3.4 kHz low-pass filter.
    ax = axes('Parent', f, 'Position', [.085 .28 .37 .56]);
    plot(ax, v.rawHz/1000, 100*v.cumulative, 'Color', ink, 'LineWidth', 1.5);
    hold(ax, 'on');

    cutoffKHz = v.cutoff / 1000;
    nyquistKHz = v.inputFs / 2000;
    plot(ax, [cutoffKHz cutoffKHz], [0 100], '--', 'Color', rust, 'LineWidth', 1);
    plot(ax, cutoffKHz, 100*v.retained, 'o', 'Color', rust, 'MarkerFaceColor', rust, 'MarkerSize', 4);
    plot(ax, v.f99/1000, 99, 'x', 'Color', ink, 'MarkerSize', 5);

    title(ax, 'Energy in the recording');
    xlabel(ax, 'Frequency (kHz)');
    ylabel(ax, 'Energy (%)');

    set(ax, 'XLim', [0 nyquistKHz], 'YLim', [0 104], ...
        'XTick', linspace(0, nyquistKHz, 5), 'YTick', [0 50 100]);
    style_axes(ax);

    % Start a short excerpt 4 ms before the peak sample, rounded down
    % to a millisecond. Use the same starting point in the quantizer plots.
    [~, peakSample] = max(abs(v.x));
    startMs = min(max(0, floor(1000*v.ts(peakSample)) - 4), floor(1000*v.ts(end)) - 14);
    refMs = 1000*v.t - startMs;
    sourceMs = 1000*v.ts - startMs;

    % Superimpose the reference and its ideal reconstruction on an 8 ms
    % window of active speech; the horizontal axis is relative to its start.
    ax = axes('Parent', f, 'Position', [.575 .28 .395 .56]);
    take = refMs >= 0 & refMs <= 8;

    plot(ax, refMs(take), v.ref(take), 'Color', ink, 'LineWidth', 1.7);
    hold(ax, 'on');
    plot(ax, refMs(take), v.ideal(take), '--', 'Color', rust, 'LineWidth', 1.25);

    title(ax, 'Reconstructed speech');
    xlabel(ax, 'Time in excerpt (ms)');
    ylabel(ax, 'Amplitude');

    set(ax, 'XLim', [0 8], 'XTick', 0:2:8);
    style_axes(ax);

    export_plot(f, folder, 'speech_sampling');

    % 5. Compare the three quantizer resolutions

    % Plot the same short interval for M = 2, 4 and 16. The stair-step
    % curves reveal the discrete amplitude levels of each quantizer.
    f = new_figure(7.1, 1.95);
    take = sourceMs >= 0 & sourceMs <= 14;

    for j = 1:3
        ax = axes('Parent', f, 'Position', [.099+.315*(j-1), .28, .245, .55]);

        plot(ax, sourceMs(take), v.x(take), 'Color', ink, 'LineWidth', 1.35);
        hold(ax, 'on');

        q = src.quant{j};
        stairs(ax, sourceMs(take), q.values(take), 'Color', rust, 'LineWidth', 1.05);

        title(ax, sprintf('%d levels', q.M));
        xlabel(ax, 'Time in excerpt (ms)');

        if j == 1
            ylabel(ax, 'Amplitude');
        end

        set(ax, 'XLim', [0 14], 'YLim', [-1 1], 'YTick', [-.8 0 .8], 'XTick', [0 7 14]);
        style_axes(ax);
    end

    export_plot(f, folder, 'quantization');

    % 6. Plot simulated BER and analytical reference curves

    f = new_figure(7.1, 3.0);
    ax = axes('Parent', f, 'Position', [.105 .19 .855 .74]);
    hold(ax, 'on');

    % Evaluate the AWGN and average Rayleigh BER formulas on a fine
    % Eb/N0 grid to draw smooth analytical reference curves.
    fine = linspace(ber.db(1), ber.db(end), 220);
    g = 10.^(fine/10);

    h1 = plot(ax, fine, .5*erfc(sqrt(g)), '-', 'Color', teal, 'LineWidth', 1.5);
    h2 = plot(ax, fine, .5*(1-sqrt(g./(1+g))), '--', 'Color', rust, 'LineWidth', 1.5);

    % Color distinguishes the two channels. Marker shape distinguishes
    % BPSK and QPSK. Store handles to control the legend order.
    handles = cell(2, 2);
    cols = {teal, rust};
    markers = {'o', '+'};

    for ch = 1:2
        for m = 1:2
            y = reshape(ber.ber(ch,m,:), 1, []);
            positive = y > 0;

            % Plot measured, nonzero BER values at the test Eb/N0 points.
            handles{ch, m} = plot(ax, ber.db(positive), y(positive), markers{m}, ...
                'LineStyle', 'none', 'Color', cols{ch}, 'MarkerSize', 6+(m==2), ...
                'LineWidth', 1.1);

            % Zero cannot appear on a logarithmic axis. Draw a triangle
            % at the one-sided confidence upper bound for zero errors.
            if any(~positive)
                plot(ax, ber.db(~positive), ber.upperZero*ones(1,nnz(~positive)), 'v', ...
                    'LineStyle', 'none', 'Color', gray, 'MarkerSize', 6, 'LineWidth', 1);
            end
        end
    end

    % A logarithmic vertical scale makes errors spanning several orders
    % of magnitude visible in the same figure.
    set(ax, 'YScale', 'log', 'YLim', [1e-8 .5], 'XLim', [-.25, 12.25], 'XTick', 0:2:12, ...
        'YTick', 10.^(-8:0));

    xlabel(ax, 'E_b/N_0 (dB)');
    ylabel(ax, 'Bit error rate');
    style_axes(ax);
    set(ax, 'YMinorGrid', 'off');

    leg = legend(ax, [h1,h2,handles{1,1},handles{1,2},handles{2,1},handles{2,2}], ...
        {'AWGN theory', 'Rayleigh theory', 'AWGN BPSK', 'AWGN QPSK', 'Rayleigh BPSK', 'Rayleigh QPSK'}, ...
        'Location', 'southwest');

    set(leg, 'FontSize', 8, 'Box', 'off');

    export_plot(f, folder, 'ber');

    % 7. Compare clean and received speech at 6 dB

    % Include the transition from quiet to active speech. Start about
    % 0.15 s before the first sample that reaches 10% of peak magnitude.
    f = new_figure(7.1, 1.95);
    onset = v.ts(find(abs(v.x) >= 0.10 * max(abs(v.x)), 1));
    windowLength = min(0.40, v.t(end));
    windowStart = max(0, min(floor(100*(onset - .15))/100, v.t(end) - windowLength));
    windowEnd = windowStart + windowLength;
    take = v.t >= windowStart & v.t <= windowEnd;

    signal = {v.ref, sp.examples{1}, sp.examples{2}};
    labels = {'Clean reference', 'QPSK / AWGN', 'QPSK / Rayleigh'};
    colors = {ink, teal, rust};

    % Use a common display limit large enough for all recovered peaks.
    peakInWindow = max(cellfun(@(x) max(abs(x(take))), signal));
    amplitudeLimit = max(1, ceil(10*peakInWindow)/10);

    for j = 1:3
        % Leave space after the last panel for the final time tick label.
        ax = axes('Parent', f, 'Position', [.078+.322*(j-1), .29, .253, .54]);
        plot(ax, v.t(take), signal{j}(take), 'Color', colors{j}, 'LineWidth', .55);

        xlabel(ax, 'Time (s)');

        if j == 1
            ylabel(ax, 'Amplitude');
        end

        title(ax, labels{j});
        set(ax, 'XLim', [windowStart windowEnd], 'YLim', [-amplitudeLimit amplitudeLimit], ...
            'YTick', [-1 0 1], 'XTick', linspace(windowStart, windowEnd, 3));

        style_axes(ax);
    end

    export_plot(f, folder, 'received_speech');

    % 8. Shared figure-formatting and export functions

    function f = new_figure(w, h)
    % NEW_FIGURE  Create an offscreen figure at a fixed physical size.

        % Match the screen and paper dimensions to preserve the layout
        % when exporting the raster image.
        f = figure('Visible', 'off', 'Color', 'white', 'Units', 'inches', 'Position', [1 1 w h], ...
            'PaperUnits', 'inches', 'PaperSize', [w h], 'PaperPosition', [0 0 w h], ...
            'DefaultAxesFontName', 'Helvetica', 'DefaultTextFontName', 'Helvetica');
    end


    function style_axes(ax)
    % STYLE_AXES  Apply common typography, grid and line formatting.

        set(ax, 'FontSize', 8.5, 'LineWidth', .65, 'Box', 'off', 'TickDir', 'out', ...
            'XColor', ink, 'YColor', ink, 'GridColor', pale, 'XGrid', 'on', 'YGrid', 'on');
    end


    function export_plot(f, dirPath, stem)
    % EXPORT_PLOT  Save a high-resolution PNG and close the figure.

        % The 220 DPI format is suitable for the printed project report.
        print(f, fullfile(dirPath, [stem '.png']), '-dpng', '-r220');
        close(f);
    end

end
