function trial = link_app(modulation, channel, ebn0dB, M, coding, playAudio, wavPath, outDir)
% LINK_APP  Interactive application for experimenting with the speech link.
%
% Usage:
%   link_app
%   trial = link_app('QPSK','Rayleigh',6,16,'huffman',false)
%
% Choose a modulation, channel, Eb/N0, quantization resolution and coding
% method. Optional inputs select a recording and output directory.
% Setting playAudio to true plays both the reference and recovered signal.

    % 1. Locate the project and obtain the transmission settings

    root = fileparts(mfilename('fullpath'));
    addpath(fullfile(root, 'src'));

    % Calling without arguments opens a text menu. The prompt helper
    % accepts a default when the user presses Enter.
    if nargin == 0
        fprintf('\nEECE 442 | Speech link experiment\nPress Enter to accept a default.\n');

        modulation = prompt('Modulation (BPSK/QPSK)', 'QPSK');
        channel = prompt('Channel (AWGN/Rayleigh)', 'Rayleigh');
        ebn0dB = str2double(prompt('Eb/N0 in dB (Inf for a noiseless channel)', '6'));
        M = str2double(prompt('Quantization levels (2 to 256)', '16'));
        coding = prompt('Source coding (fixed/huffman)', 'fixed');
        playAudio = strcmpi(prompt('Play the reference and received audio (y/n)', 'y'), 'y');

    elseif nargin < 5
        error('link_app:Arguments', 'Supply modulation, channel, Eb/N0, M and source coding.');

    elseif nargin < 6
        playAudio = false;
    end

    % These defaults also allow the function to be called programmatically
    % with only the five required settings.
    if nargin < 7 || isempty(wavPath)
        % Use the native-rate WAV decoded from the group's M4A recording.
        wavPath = fullfile(root, 'audio', 'EECE442_Audio.wav');
    end

    if nargin < 8 || isempty(outDir)
        outDir = fullfile(root, 'experiment');
    end

    validateattributes(M, {'numeric'}, {'scalar', 'integer', '>=', 2, '<=', 256});

    % Initialize audio device access before processing the recording.
    % If no playback device is available, the WAV exports remain usable.
    if playAudio
        try
            devices = audiodevinfo();

            if isempty(devices.output)
                error('link_app:AudioDevice', 'No audio output device found.');
            end
        catch err
            fprintf('Playback device unavailable (%s). WAV files will be generated.\n', err.message);
            playAudio = false;
        end
    end

    previous = rng;
    restore = onCleanup(@() rng(previous));

    % 2. Prepare the source signal and encode it

    % Create the band-limited 8 kHz speech samples, then convert the
    % quantizer indices to fixed-length words or Huffman codewords.
    v = prepare_speech(wavPath);
    q = uniform_quantizer(v.x, M);
    [bits, meta] = source_encode(q.index, M, coding, 160);

    % 3. Run the selected communication link

    % Fix the random seed so repeated experiments with the same input
    % give reproducible noise, fading and received samples.
    rng(5442, 'twister');
    trial = speech_trial(v, q, bits, meta, modulation, channel, ebn0dB);

    % 4. Export the reference and recovered audio

    if ~exist(outDir, 'dir')
        mkdir(outDir);
    end

    % Both audio files are exported with the same playback gain.
    save_audio(fullfile(outDir, 'reference.wav'), v.ref, v.fsRef);
    save_audio(fullfile(outDir, 'received.wav'), trial.wave, v.fsRef);

    % 5. Display the performance measurements

    % Report source rate, BER, waveform distortion and frame losses
    % so the user can compare different transmission settings directly.
    fprintf('%s | %s | %g dB | %d levels | %s\n', upper(modulation), channel, ebn0dB, M, coding);

    fprintf('%d payload bits, %.3f bits/sample.  BER %.5g (%d errors).\n', ...
        trial.nbits, trial.nbits/numel(v.x), trial.ber, trial.bitErrors);

    fprintf('Waveform SNR %.2f dB, MSE %.5g, %d/%d erased frames.\n', ...
        trial.snr, trial.mse, trial.erasedFrames, trial.frames);

    fprintf('Listening files: %s\n', outDir);

    % 6. Play the two audio clips when requested

    if playAudio
        try

            % Play the reference, 0.35 s of silence and the received signal
            % as one track. Both clips share the gain used for WAV export.
            gap = zeros(round(.35 * v.fsRef), 1);
            playback = .5 * [v.ref(:); gap; trial.wave(:)];
            player = audioplayer(playback, v.fsRef);

            % Wait for both clips to finish before returning to MATLAB.
            playblocking(player);

        catch err

            % If a playback device is unavailable, the exported WAV files
            % can still be opened independently.
            fprintf('Playback device unavailable (%s). Open the two exported WAVs.\n', err.message);
        end
    end

end


function value = prompt(label, default)
% PROMPT  Read a text entry and substitute a default for an empty response.

    % Input is read as text so entered values are never evaluated as code.
    value = strtrim(input(sprintf('%s [%s]: ', label, default), 's'));

    if isempty(value)
        value = default;
    end

end
