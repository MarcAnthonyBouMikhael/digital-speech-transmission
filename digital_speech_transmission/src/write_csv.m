function write_csv(path, headers, rows)
% WRITE_CSV  Export mixed numerical and text data as a CSV table.
%
% Inputs:
%   path    - Output filename.
%   headers - Cell array of column names.
%   rows    - Cell array of result rows.

    % 1. Open the output file

    fid = fopen(path, 'w');

    if fid < 0
        error('write_csv:Open', 'Cannot open %s.', path);
    end

    % Close the file automatically when the function finishes or errors.
    cleanup = onCleanup(@() fclose(fid));

    % Put the column headings above the numerical results.
    data = [headers; rows];

    % 2. Write each row and column

    for i = 1:size(data, 1)
        for j = 1:size(data, 2)

            % Insert commas between fields, omitting the first delimiter.
            if j > 1
                fprintf(fid, ',');
            end

            v = data{i, j};

            % Preserve numerical precision. Text fields use quotation
            % marks; doubling embedded quotes keeps the CSV valid.
            if isnumeric(v) || islogical(v)
                fprintf(fid, '%.15g', v);
            else
                fprintf(fid, '"%s"', strrep(char(v), '"', '""'));
            end
        end

        fprintf(fid, '\n');
    end

end
