function model = huffman_model(counts)
% HUFFMAN_MODEL  Build a binary Huffman tree from empirical symbol counts.
%
% Input:
%   counts - Occurrence count for each quantization level.
%
% Output:
%   model  - Tree branches, root, binary codewords and codeword lengths.
%
% When counts tie, the lower node number is selected first. A source
% containing just one distinct symbol uses the one-bit codeword 0.

    % 1. Prepare the symbol weights and tree storage

    validateattributes(counts, {'numeric'}, ...
        {'vector', 'nonempty', 'finite', 'integer', 'nonnegative'});

    counts = double(counts(:).');
    M = numel(counts);

    if ~any(counts)
        error('huffman_model:Empty', 'At least one count must be positive.');
    end

    % A binary tree with M possible leaves has at most 2*M-1 nodes.
    % Only symbols that actually occur are active. Infinite weights keep
    % inactive nodes out of the minimum-weight search.
    weights = inf(1, 2*M-1);
    active = find(counts > 0);
    weights(active) = counts(active);

    parent = zeros(size(weights));
    branch = false(size(weights));

    model.left = zeros(size(weights));
    model.right = zeros(size(weights));
    model.words = cell(1, M);
    model.lengths = zeros(1, M);
    model.M = M;

    % Handle the special case of one occupied quantization level.
    if isscalar(active)
        model.root = active;
        model.words{active} = false;
        model.lengths(active) = 1;
        return
    end

    % 2. Build the Huffman tree

    % The Huffman algorithm repeatedly joins the two least frequent
    % active nodes. Each new parent receives their combined weight.
    for node = M+1:M+numel(active)-1

        % Select and deactivate the two smallest remaining weights.
        [a, left] = min(weights);
        weights(left) = Inf;

        [b, right] = min(weights);
        weights(right) = Inf;

        % Create a parent node. Assign bit 0 to the left branch and
        % bit 1 to the right branch; store both child relationships.
        weights(node) = a + b;
        parent([left, right]) = node;
        branch(right) = true;

        model.left(node) = left;
        model.right(node) = right;
    end

    % The final merged node is the root of the complete prefix tree.
    model.root = node;

    % 3. Extract the codeword for each occupied symbol

    % Walk from each leaf up to the root, collecting branch bits.
    % Reverse the sequence to obtain the codeword read from root to leaf.
    for leaf = active
        child = leaf;
        reversed = false(1, 0);

        while parent(child) ~= 0
            reversed(end+1) = branch(child); %#ok<AGROW> Tree depth is small.
            child = parent(child);
        end

        model.words{leaf} = fliplr(reversed);
        model.lengths(leaf) = numel(reversed);
    end

end
