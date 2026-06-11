function f = wakeObjective(x, fr_Hz, t_s, wp, direction)
% Internal processing note.
Wfit = wakeFromParameters(x, fr_Hz, t_s, direction);
r = Wfit(:) - wp(:);
f = sum(r.^2);
if ~isfinite(f)
    f = realmax;
end
end
