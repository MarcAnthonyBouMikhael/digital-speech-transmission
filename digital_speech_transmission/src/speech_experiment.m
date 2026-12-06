function r = speech_experiment(v, outDir)
% SPEECH_EXPERIMENT  Transmit real speech using 8-bit PCM over both channels.
%
% Inputs:
%   v      - Prepared speech signal, including its reference and samples.
%   outDir - Directory for the speech results and reconstructed audio.
%
% Output:
%   r      - Ideal speech SNR, Eb/N0 settings and selected waveforms for plots.

    % 1. Prepare the audio output folder and encode the speech

    audioDir = fullfile(outDir, 'audio');

    if ~exist(audioDir, 'dir')
        mkdir(audioDir);
    end

    % A 256-level uniform quantizer requires eight bits per sample.
    % Fixed-length PCM gives each sample its own word, so a bit error
    % changes its amplitude without shifting the later sample boundaries.
    q = uniform_quantizer(v.x, 256);
    [bits, meta] = source_encode(q.index, 256, 'fixed', 160);

    % 2. Establish the ideal transmission reference

    % Recover the same payload without channel noise. The difference
    % from the clean input then represents quantization error alone.
    ideal = speech_trial(v, q, bits, meta, 'BPSK', 'AWGN', Inf);
    assert(ideal.bitErrors == 0 && ideal.symbolErrors == 0);

    % Export both clean and ideal PCM references at the same gain.
    save_audio(fullfile(audioDir, 'reference.wav'), v.ref, v.fsRef);
    save_audio(fullfile(audioDir, 'ideal_pcm.wav'), ideal.wave, v.fsRef);

    r.baseline = ideal.snr;
    r.db = [0, 6, 10];
    mods = {'BPSK', 'QPSK'};
    channels = {'AWGN', 'Rayleigh'};

    rows = cell(13, 10);
    rows(1, :) = {'ideal', 'BPSK', Inf, ideal.nbits, 0, 0, ideal.mse, ideal.snr, 0, 'ideal_pcm.wav'};

    ir = 1;
    listening = cell(2, 2);

    % 3. Transmit and reconstruct the speech under each channel condition

    % Use the same speech payload for every comparison. Vary only the
    % modulation, channel and Eb/N0, with reproducible independent noise.
    for ch = 1:2
        for m = 1:2
            for j = 1:numel(r.db)
                db = r.db(j);
                seed = 4000 + 100*ch + 10*m + j;
                rng(seed, 'twister');

                % Recover the PCM samples and obtain BER, MSE and SNR.
                a = speech_trial(v, q, bits, meta, mods{m}, channels{ch}, db);

                % Export the reconstructed waveform at the reference
                % sample rate (16 kHz) for direct listening comparisons.
                file = sprintf('%s_%s_%ddB.wav', lower(mods{m}), lower(channels{ch}), db);
                save_audio(fullfile(audioDir, file), a.wave, v.fsRef);

                ir = ir + 1;
                rows(ir, :) = {channels{ch}, mods{m}, db, a.nbits, a.bitErrors, ...
                    a.ber, a.mse, a.snr, seed, file};

                % Retain all four 6 dB waveforms for the listening track.
                % The two QPSK examples are also used in the report plot.
                if db == 6
                    listening{ch, m} = a.wave;

                    if m == 2
                        r.examples{ch} = a.wave;
                    end
                end
            end
        end
    end

    % 4. Save the numerical speech-quality measurements

    write_csv(fullfile(outDir, 'speech.csv'), {'channel', 'modulation', 'EbN0_dB', ...
        'payload_bits', 'bit_errors', 'BER', 'MSE', 'waveform_SNR_dB', 'link_seed', 'wav_file'}, rows);

    % 5. Assemble the listening comparison

    % Concatenate the clean reference, AWGN BPSK/QPSK and Rayleigh
    % BPSK/QPSK. A half-second silence separates consecutive recordings.
    % All five segments use the same playback gain.
    gap = zeros(1, round(.5*v.fsRef));
    comparison = [v.ref, gap, listening{1,1}, gap, listening{1,2}, gap, listening{2,1}, gap, listening{2,2}];

    save_audio(fullfile(audioDir, 'listen_6dB.wav'), comparison, v.fsRef);

end
