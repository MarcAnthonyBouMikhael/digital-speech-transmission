function r = source_experiment(v, outDir)
% SOURCE_EXPERIMENT  Compare quantization and source-coding performance.
%
% Inputs:
%   v      - Band-limited speech reference and 8 kHz samples.
%   outDir - Folder for the source-coding results.
%
% Output:
%   r      - The three quantizer designs and their quantized signals.
%
% For every quantizer, compare fixed-length and Huffman payloads,
% first on a noiseless link and then on a BPSK/AWGN link at 6 dB.

    % 1. Set the quantizer sizes and allocate result storage

    % Compare two-level, four-level and sixteen-level quantization.
    % Each source frame contains at most 160 samples (20 ms at 8 kHz).
    r.M = [2, 4, 16];
    r.quant = cell(size(r.M));

    summary = cell(6, 15);
    codes = cell(sum(r.M), 9);

    ir = 0;
    ic = 0;
    frame = 160;

    % 2. Design the quantizer and codebook for each resolution

    for j = 1:numel(r.M)
        M = r.M(j);
        q = uniform_quantizer(v.x, M);
        r.quant{j} = q;

        % Construct the optimal instantaneous code from the observed counts.
        tree = huffman_model(q.counts);
        width = ceil(log2(M));

        % Record the complete set of thresholds, levels, symbol counts,
        % probabilities and binary words for the report and codebook CSV.
        for i = 1:M
            ic = ic + 1;
            edges = [q.low, q.thr, q.high];

            codes(ic, :) = {M, i-1, edges(i), edges(i+1), q.levels(i), q.counts(i), ...
                q.prob(i), dec2bin(i-1, width), char('0'+tree.words{i})};
        end

        % 3. Compare fixed-length and Huffman coding

        for method = {'fixed', 'huffman'}
            name = method{1};
            [bits, meta] = source_encode(q.index, M, name, frame, tree);

            % First verify exact recovery of every quantized index under
            % ideal transmission. Only quantization distortion should remain.
            rng(3000+M, 'twister');
            ideal = speech_trial(v, q, bits, meta, 'BPSK', 'AWGN', Inf);

            assert(ideal.symbolErrors == 0 && ideal.bitErrors == 0 && ideal.erasedFrames == 0);
            assert(abs(ideal.mse - q.mse) < 1e-14);

            % Use a noisy link to measure the additional distortion from
            % bit errors and, for Huffman, possible frame synchronization loss.
            actual = speech_trial(v, q, bits, meta, 'BPSK', 'AWGN', 6);

            % The mean source code length is the bit count divided by the
            % sample count. It must match the probability-weighted word lengths.
            L = numel(bits) / numel(v.x);

            if strcmp(name, 'huffman')
                assert(abs(L - sum(q.prob .* tree.lengths)) < 1e-12);
            end

            % Store one row per quantizer and coding method.
            ir = ir + 1;
            summary(ir, :) = {M, name, q.delta, q.mse, q.entropy, L, numel(bits), ...
                ideal.symbolErrors, actual.bitErrors, actual.ber, actual.mse, actual.snr, ...
                actual.erasedFrames, actual.frames, 3000+M};
        end
    end

    % 4. Export source-coding measurements and codebooks

    % Save exact numerical results, including payload lengths, entropy,
    % distortion measures and the random seed used for each transmission.
    write_csv(fullfile(outDir, 'source.csv'), {'M', 'coding', 'step', 'quantizer_MSE', 'entropy', ...
        'avg_bits_per_sample', 'payload_bits', 'ideal_symbol_errors', 'bit_errors_6dB', ...
        'BER_6dB', 'end_to_end_MSE_6dB', 'end_to_end_SNR_dB_6dB', 'erased_frames_6dB', ...
        'total_frames', 'link_seed'}, summary);

    write_csv(fullfile(outDir, 'codebooks.csv'), {'M', 'index_zero_based', 'lower_edge', ...
        'upper_edge', 'level', 'count', 'probability', 'fixed_word', 'huffman_word'}, codes);

end
