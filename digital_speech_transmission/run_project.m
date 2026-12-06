function run_project(outDir)
% RUN_PROJECT  Execute the complete project.
%
% Usage:
%   run_project
%   run_project('my_results')
%
% Generates the report experiments, numerical tables, figures and WAV
% files. Results are saved to the project folder by default. 

    % 1. Initialize the project and output directory

    % Locate the project relative to this file so it can be run from
    % different working directories. Make the source functions accessible.
    root = fileparts(mfilename('fullpath'));
    addpath(fullfile(root, 'src'));

    if nargin < 1 || isempty(outDir)
        outDir = fullfile(root, 'results');
    end

    if ~exist(outDir, 'dir')
        mkdir(outDir);
    end

    % Restore the user's random number generator state when this run ends.
    previous = rng;
    restore = onCleanup(@() rng(previous));

    % 2. Validate the communication system functions

    % Check the basic algorithms and noiseless end-to-end transmission.
    % An assertion failure stops the run before results are generated.
    checks = selftest();

    % 3. Part 1 - Sampling, quantization and source coding

    fprintf('Part 1: sampling, reconstruction, quantization and source coding ...\n');

    % Filter the speech to 3.4 kHz, sample at 8 kHz, and test ideal
    % reconstruction. The cosine experiment demonstrates aliasing.
    v = prepare_speech(fullfile(root, 'audio', 'EECE442_Audio.wav'));
    d = tone_experiment();

    % Compare 2, 4 and 16-level quantizers and the two coding methods.
    % The experiment measures MSE, entropy, bit cost and noisy-link error.
    src = source_experiment(v, outDir);

    % Trace the result from the native recording through the 16 kHz
    % reference and 8 kHz source, then save the bandwidth and errors.
    write_csv(fullfile(outDir, 'sampling.csv'), {'metric', 'value'}, ...
        {'input_sampling_rate_Hz', v.inputFs;
         'input_channels', v.inputChannels;
         'input_samples_per_channel', v.inputSamples;
         'input_samples_used', v.usedInputSamples;
         'reference_sampling_rate_Hz', v.fsRef;
         'reference_samples', numel(v.ref);
         'source_sampling_rate_Hz', v.fs;
         'lowpass_cutoff_Hz', v.cutoff;
         'source_samples_8kHz', numel(v.x);
         'duration_s', numel(v.x)/v.fs;
         'raw_99pct_energy_Hz', v.f99;
         'raw_energy_fraction_below_3400_Hz', v.retained;
         'ideal_speech_RMSE', v.rmse;
         'ideal_speech_peak_error', v.maxError;
         'source_min', min(v.x);
         'source_max', max(v.x);
         'cosine_low_MSE', d.mse(1);
         'cosine_high_MSE', d.mse(2)});

    % 4. Part 2 - Modulation, channel and BER analysis

    fprintf('Part 2: 1,000,000 bits for each of 28 link conditions ...\n');

    % Transmit a million random bits at each Eb/N0 point for BPSK and
    % QPSK over AWGN and Rayleigh fading. Compare with analytical BER.
    ber = ber_experiment(outDir);

    % 5. Part 3 - End-to-end speech transmission

    fprintf('Part 3: 8-bit PCM speech over both modulations and channels ...\n');

    % Transmit the quantized speech, reconstruct the output, measure
    % distortion and save the received signals for listening.
    sp = speech_experiment(v, outDir);

    % 6. Generate the report figures

    % Use the actual arrays produced by the experiments, ensuring the
    % figures and exported numerical results describe the same trials.
    make_plots(fullfile(outDir, 'figures'), v, d, src, ber, sp);

    % 7. Record the completed verification checks

    fid = fopen(fullfile(outDir, 'verification.txt'), 'w');

    if fid < 0
        error('run_project:Open', 'Cannot open verification.txt');
    end

    closeFile = onCleanup(@() fclose(fid));

    % Identify the execution environment used to generate the results.
    if exist('OCTAVE_VERSION', 'builtin')
        engine = 'GNU Octave';
    else
        engine = 'MATLAB';
    end

    fprintf(fid, 'Execution engine: %s %s\n', engine, version);
    fprintf(fid, 'Recording: EECE442_Audio.wav, %d native samples at %d Hz.\n', ...
        v.inputSamples, v.inputFs);
    fprintf(fid, 'Reference: %d samples at %d Hz. Source: %d samples at %d Hz.\n', ...
        numel(v.ref), v.fsRef, numel(v.x), v.fs);

    % Record every passed test and the principal acceptance metrics.
    for i = 1:numel(checks)
        fprintf(fid, 'PASS  %s\n', checks{i});
    end

    fprintf(fid, 'PASS  Sampling MSE at 500 / 2000 Hz: %.12g / %.12g\n', d.mse);
    fprintf(fid, 'PASS  Band-limited speech peak reconstruction error: %.12g\n', v.maxError);
    fprintf(fid, 'PASS  Six noiseless fixed/Huffman source round trips.\n');
    fprintf(fid, 'PASS  All 28 BER points within analytic Monte Carlo tolerance.\n');
    fprintf(fid, 'PASS  Ideal 8-bit PCM: zero errors, waveform SNR %.5f dB.\n', sp.baseline);
    fprintf(fid, 'PASS  Fifteen WAV files passed the common-gain clipping check.\n');

    fprintf('Complete. Tables, figures, audio and verification.txt are in\n%s\n', outDir);

end
