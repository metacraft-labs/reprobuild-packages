# SQL over files: the shared GROUP BY fixture

`sales.csv` is the input every SQL-over-files recipe (`trdsql`, `sq`,
`octosql`, `textql`) queries in its build-output test, with the same
statement in each tool's own syntax:

    SELECT city, COUNT(*) AS n, SUM(amount) AS total
    FROM <sales.csv> GROUP BY city ORDER BY city

`group-by-city.csv` is the output each of them must print, as CSV with a
header row. The four tests compare byte for byte, so a tool that names a
column differently, types `amount` as text and sums it as a float, or
drops the header fails the same comparison.
