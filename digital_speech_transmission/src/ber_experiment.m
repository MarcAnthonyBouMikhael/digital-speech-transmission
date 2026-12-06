function r = ber_experiment(outDir)
% BER_EXPERIMENT  Measure BER for BPSK and Gray QPSK over two channels.
%
% Input:
%   outDir - Directory in which to save ber.csv.
%
% Output:
%   r      - Simulated error counts, BER, theoretical curves and test settings.
%
% Every point uses one million bits. The common data vector is reused,
% with independently seeded channel and noise realizations per condition.

    % 1. Define the simulation parameters

    r.n = 1e6;
    r.db = 0:2:12;
    r.mods = {'BPSK', 'QPSK'};
    r.channels = {'AWGN', 'Rayleigh'};

    % Generate a reproducible vector of independent, equiprobable bits.
    rng(442, 'twister');
    bits = rand(1, r.n) >= 0.5;

    % 2. Calculate the theoretical bit error probabilities

    % Convert Eb/N0 from dB to a linear ratio. Coherent BPSK and Gray
    % QPSK have the same theoretical bit error probability at equal Eb/N0.
    gamma = 10.^(r.db / 10);
    r.theory = [0.5*erfc(sqrt(gamma)); 0.5*(1-sqrt(gamma./(1+gamma)))];

    % Row 1 is the AWGN expression and row 2 is the average over Rayleigh
    % fading. Both rows use the same linear Eb/N0 values.

    % Store error counts in a channel-by-modulation-by-Eb/N0 array.
    r.errors = zeros(2, 2, numel(r.db));
    rows = cell(4*numel(r.db), 8);
    row = 0;

    % Calculate the exact one-sided 95% confidence upper bound used in
    % the AWGN plot when no bit errors are observed.
    r.upperZero = -expm1(log(.05) / r.n);

    % 3. Simulate all combinations of channel, modulation and Eb/N0

    for ch = 1:2
        for m = 1:2
            for j = 1:numel(r.db)

                % Use a separate, reproducible noise and fading realization.
                seed = 2000 + 100*ch + 10*m + j;
                rng(seed, 'twister');

                % Modulate, transmit, compensate and demodulate.
                rx = transmit_bits(bits, r.mods{m}, r.channels{ch}, r.db(j));

                % Count unequal transmitted and received bits. Dividing
                % this count by the payload size gives the measured BER.
                count = nnz(rx ~= bits);
                p = r.theory(ch, j);

                r.errors(ch, m, j) = count;
                row = row + 1;
                rows(row, :) = {r.channels{ch}, r.mods{m}, r.db(j), r.n, count, count/r.n, p, seed};

                % Compare the error count with its theoretical expectation.
                % The two QPSK bits share one fade, so a factor of two is
                % used in the variance bound for that fading case.
                factor = 1 + (ch == 2 && m == 2);

                assert(abs(count - r.n*p) <= 6*sqrt(factor*r.n*p*(1-p)) + 6, ...
                    'BER disagrees with theory beyond the Monte Carlo audit tolerance.');
            end
        end
    end

    % 4. Export the results and calculate measured BER

    % Preserve the true number of errors, including zero-error trials.
    write_csv(fullfile(outDir, 'ber.csv'), ...
        {'channel', 'modulation', 'EbN0_dB', 'bits', 'bit_errors', 'BER', 'theory_BER', 'link_seed'}, rows);

    r.ber = r.errors ./ r.n;

end
