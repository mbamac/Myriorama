<!--
Myriorama
Copyright © 2026 Maciej Bartosiak
SPDX-License-Identifier: GPL-3.0-or-later
-->

# Functions {#functions}

Functions calculate values you can’t write with operators alone, such as a sum, a date, or a loan payment. This chapter lists every function, grouped by category in the same order as Help > Functions Reference.

## Using functions {#using-functions}

Write a function in a formula by its name, followed by its arguments in parentheses, separated by commas or semicolons, such as `Total = SUM(January .. March)`. Function names can be written in uppercase or lowercase. A name can also start with `@`, such as `@SUM(Sales)`.

To insert a function while you write a formula, click Functions… in the formula bar, choose the function, and click Insert. The function goes into the formula with placeholders for the arguments that you must give. To read about functions without writing a formula, choose Help > Functions Reference.

## Reading a signature {#reading-a-signature}

Each function below starts with its signature, such as `ROUNDUP(x, n, [type])`:

- The words in parentheses are placeholders for the arguments.
- An argument in brackets is optional. You can leave out optional arguments from the end only.
- `list` stands for one or more values or references. A reference in a list stands for all the cells it names; empty cells of a range are left out. In `CHOOSE`, the list is the values to choose from, one per argument.
- `range`, `group`, and the `values` and `search` arguments of `LOOKUP` and the SELECT functions stand for one reference to a group, a category, or a range of items, which stands for all its cells.
- An argument followed by `, …` can be repeated: give as many as you need, such as the keys of the SELECT functions.
- A function without parentheses, such as `PI` or `TODAY`, is written by its name alone.

## Error and NA {#error-and-na}

In most functions, when an argument is `Error`, the result is `Error`; when an argument is `NA`, the result is `NA`; and when there are both, the result is `Error`. These functions follow their own rules:

- `IF` and `CHOOSE` look only at the condition or position and at the value they choose.
- `ISERR`, `ISNA`, `ISEMPTY`, `ISNUMBER`, and `ISSTRING` test values and never give `Error` or `NA` themselves.
- `COUNT`, `PURECOUNT`, `GROUPCOUNT`, and `SELECTCOUNT` count cells holding `Error` or `NA`.
- `LOOKUP` and the SELECT functions look only at the keys and at the values they choose.
- `N` and `S` look only at the first cell of their range.

Where a function expects a number, text counts as 0. A function gives `Error` when its result isn’t a finite number.

## Calendar functions {#calendar-functions}

### D360 {#fn-d360}

`D360(start, end)`

Gives the number of days between two dates in a year of twelve 30-day months.

### DATE {#fn-date}

`DATE(year, month, day)`

Gives the date number of a day.

The year is 1900 to 2099, or 0 to 199 counted from 1900.

### DATEDIF {#fn-datedif}

`DATEDIF(start, end, format)`

Gives the time between two dates.

Format "y" gives whole years, "m" whole months, "d" days, "md" days without the months and years, "ym" months without the years, "yd" days without the years. Start can’t be later than end.

### DATEINFO {#fn-dateinfo}

`DATEINFO(date, attribute)`

Gives a fact about a date.

Attribute 1 gives the short day name, 2 the day name, 3 the day of the week (0 = Monday), 4 the week of the year, 5 the short month name, 6 the month name, 7 the days in the month, 8 the days left in the month, 9 the date number of the last day of the month, 10 the quarter, 11 whether the year is a leap year, 12 the day of the year, 13 the days left in the year.

### DATEVALUE {#fn-datevalue}

`DATEVALUE(string)`

Gives the date number of a date written as text, like "23-May-87".

### DAY {#fn-day}

`DAY(date)`

Gives the day of the month of a date, 1 to 31.

### HOUR {#fn-hour}

`HOUR(time)`

Gives the hour of a time, 0 to 23.

### MINUTE {#fn-minute}

`MINUTE(time)`

Gives the minute of a time, 0 to 59.

### MONTH {#fn-month}

`MONTH(date)`

Gives the month of a date, 1 to 12.

### NOW {#fn-now}

`NOW`

Gives the date and time now as a date number with the time as its fraction.

### SECOND {#fn-second}

`SECOND(time)`

Gives the second of a time, 0 to 59.

### TIME {#fn-time}

`TIME(hour, minute, second)`

Gives the time number of an hour, minute and second: a fraction of a day.

### TIMEVALUE {#fn-timevalue}

`TIMEVALUE(string)`

Gives the time number of a time written as text, like "08:19:27 AM".

### TODAY {#fn-today}

`TODAY`

Gives the date number of today.

### WEEKDAY {#fn-weekday}

`WEEKDAY(date)`

Gives the day of the week of a date: 0 for Monday to 6 for Sunday.

### WORKDAY {#fn-workday}

`WORKDAY(start, days, [holidays], [weekends])`

Gives the date a number of working days after start, or before it when days is negative.

Holidays are dates to skip; weekends is text with the days off, 0 for Monday to 6 for Sunday, "56" when left out and "7" for none.

### YEAR {#fn-year}

`YEAR(date)`

Gives the year of a date counted from 1900: 0 to 199.

## Financial functions {#financial-functions}

### ACCRUED {#fn-accrued}

`ACCRUED(settlement, maturity, coupon, [par], [frequency], [basis])`

Gives the interest a bond has earned since its last coupon.

Par is 100 when left out; frequency is the number of coupons a year (1, 2, 4 or 12, normally 2); basis is how days are counted: 0 = 30/360 (normal), 1 = actual/actual, 2 = actual/360, 3 = actual/365.

### CTERM {#fn-cterm}

`CTERM(int, fv, pv)`

Gives the number of periods an investment of pv takes to grow to fv at the interest rate int.

### DB {#fn-db}

`DB(cost, salvage, life, period)`

Gives an asset’s depreciation in one period by the declining-balance method.

### DDB {#fn-ddb}

`DDB(cost, salvage, life, period)`

Gives an asset’s depreciation in one period by the double-declining-balance method, never below its salvage value.

### FV {#fn-fv}

`FV(pmt, int, n)`

Gives the future value of equal payments made at the end of each of n periods at the interest rate int.

### FVAL {#fn-fval}

`FVAL(pmt, int, n, [type], [pv])`

Gives the future value of equal payments and of a present amount pv.

Type 0 (normal) pays at the end of each period, type 1 at the start.

### IPAYMT {#fn-ipaymt}

`IPAYMT(prin, int, n, start, [end], [type], [fv])`

Gives the interest part of the loan payments in periods start to end.

The payments are as PAYMT gives them with the same type and fv. When end is left out, only period start counts.

### IRATE {#fn-irate}

`IRATE(n, pmt, pv, [type], [fv], [guess])`

Gives the interest rate per period at which n payments repay pv.

Guess is where the search starts, 0.1 when left out.

### IRR {#fn-irr}

`IRR(guess, range)`

Gives the internal rate of return of the cash flows in a range, the first one now.

Guess is where the search starts.

### MIRR {#fn-mirr}

`MIRR(range, finance, reinvest)`

Gives the modified internal rate of return of the cash flows in a range.

Negative flows are discounted at the finance rate, positive ones grow at the reinvest rate.

### NPER {#fn-nper}

`NPER(pmt, int, fv, [type], [pv])`

Gives the number of periods payments take to reach the future value fv, starting from pv.

Type 0 (normal) pays at the end of each period, type 1 at the start.

### NPV {#fn-npv}

`NPV(int, range)`

Gives the present value of the cash flows in a range at the interest rate int, the first one at the end of the first period.

### PAYMT {#fn-paymt}

`PAYMT(prin, int, n, [type], [fv])`

Gives the payment per period of a loan of prin over n periods.

Type 0 (normal) pays at the end of each period, type 1 at the start; fv is an amount left at the end.

### PMT {#fn-pmt}

`PMT(prin, int, n)`

Gives the payment per period of a loan of prin over n periods at the interest rate int.

### PPAYMT {#fn-ppaymt}

`PPAYMT(prin, int, n, start, [end], [type], [fv])`

Gives the principal part of the loan payments in periods start to end.

The payments are as PAYMT gives them with the same type and fv. When end is left out, only period start counts.

### PRICE {#fn-price}

`PRICE(settlement, maturity, coupon, yield, [redemption], [frequency], [basis])`

Gives the price of a bond per 100 of its face value for a yield.

Redemption is 100 when left out; frequency and basis are as in ACCRUED.

### PV {#fn-pv}

`PV(pmt, int, n)`

Gives the present value of equal payments made at the end of each of n periods at the interest rate int.

### PVAL {#fn-pval}

`PVAL(pmt, int, n, [type], [fv])`

Gives the present value of equal payments and of a future amount fv.

Type 0 (normal) pays at the end of each period, type 1 at the start.

### RATE {#fn-rate}

`RATE(fv, pv, n)`

Gives the interest rate per period at which pv grows to fv in n periods.

### SLN {#fn-sln}

`SLN(cost, salvage, life)`

Gives an asset’s depreciation per period by the straight-line method.

### SYD {#fn-syd}

`SYD(cost, salvage, life, period)`

Gives an asset’s depreciation in one period by the sum-of-the-years’-digits method.

### TERM {#fn-term}

`TERM(pmt, int, fv)`

Gives the number of equal payments made at the end of each period that reach the future value fv.

### VDB {#fn-vdb}

`VDB(cost, salvage, life, start, end, [factor], [switch])`

Gives an asset’s declining-balance depreciation from period start to end.

Factor is 2 (200%) when left out; switch 0 (normal) moves to straight-line depreciation once that gives more, 1 never does.

### YIELD {#fn-yield}

`YIELD(settlement, maturity, coupon, price, [redemption], [frequency], [basis])`

Gives the yield of a bond bought at a price per 100 of its face value.

Redemption is 100 when left out; frequency and basis are as in ACCRUED.

## Group functions {#group-functions}

### GROUPAVG {#fn-groupavg}

`GROUPAVG(group)`

Gives the average of the cells of a group or range, leaving out the totals of its groups.

Cells with text count as 0; blank cells are left out.

### GROUPCOUNT {#fn-groupcount}

`GROUPCOUNT(group)`

Gives the number of cells of a group or range that aren’t blank, leaving out the totals of its groups.

### GROUPMAX {#fn-groupmax}

`GROUPMAX(group)`

Gives the largest value of a group or range, leaving out the totals of its groups.

Cells with text count as 0; blank cells are left out.

### GROUPMIN {#fn-groupmin}

`GROUPMIN(group)`

Gives the smallest value of a group or range, leaving out the totals of its groups.

Cells with text count as 0; blank cells are left out.

### GROUPSTD {#fn-groupstd}

`GROUPSTD(group)`

Gives the standard deviation of the population in a group or range, leaving out the totals of its groups.

Cells with text count as 0; blank cells are left out.

### GROUPSTDS {#fn-groupstds}

`GROUPSTDS(group)`

Gives the standard deviation of the sample in a group or range, leaving out the totals of its groups.

Cells with text count as 0; blank cells are left out.

### GROUPSUM {#fn-groupsum}

`GROUPSUM(group)`

Adds up the cells of a group or range, leaving out the totals of its groups.

Cells with text count as 0; blank cells are left out.

### GROUPVAR {#fn-groupvar}

`GROUPVAR(group)`

Gives the variance of the population in a group or range, leaving out the totals of its groups.

Cells with text count as 0; blank cells are left out.

### GROUPVARS {#fn-groupvars}

`GROUPVARS(group)`

Gives the variance of the sample in a group or range, leaving out the totals of its groups.

Cells with text count as 0; blank cells are left out.

## Logical functions {#logical-functions}

### FALSE {#fn-false}

`FALSE`

Gives 0, the logical value false.

### IF {#fn-if}

`IF(condition, x, y)`

Gives x when the condition is true and y when it is false.

Only the value given is computed.

### ISEMPTY {#fn-isempty}

`ISEMPTY(cell)`

Gives 1 when the cell is blank and 0 otherwise.

A cell with spaces or empty text isn’t blank.

### ISERR {#fn-iserr}

`ISERR(x)`

Gives 1 when x is the value Error and 0 otherwise.

### ISNA {#fn-isna}

`ISNA(x)`

Gives 1 when x is the value NA and 0 otherwise.

### ISNUMBER {#fn-isnumber}

`ISNUMBER(x)`

Gives 1 when x isn’t text: a number, NA, Error or a blank cell.

### ISSTRING {#fn-isstring}

`ISSTRING(x)`

Gives 1 when x is text and 0 otherwise.

### TRUE {#fn-true}

`TRUE`

Gives 1, the logical value true.

## Mathematical functions {#mathematical-functions}

### ABS {#fn-abs}

`ABS(x)`

Gives the absolute value of x: the number without its sign.

### ACOS {#fn-acos}

`ACOS(x)`

Gives the angle, in radians, whose cosine is x.

x must lie between −1 and 1; the angle lies between 0 and π.

### ACOSH {#fn-acosh}

`ACOSH(x)`

Gives the inverse hyperbolic cosine of x, for x of 1 or more.

### ACOTH {#fn-acoth}

`ACOTH(x)`

Gives the inverse hyperbolic cotangent of x, for x below −1 or above 1.

### ACSCH {#fn-acsch}

`ACSCH(x)`

Gives the inverse hyperbolic cosecant of x, for x other than 0.

### ASECH {#fn-asech}

`ASECH(x)`

Gives the inverse hyperbolic secant of x, for x above 0 and up to 1.

### ASIN {#fn-asin}

`ASIN(x)`

Gives the angle, in radians, whose sine is x.

x must lie between −1 and 1; the angle lies between −π/2 and π/2.

### ASINH {#fn-asinh}

`ASINH(x)`

Gives the inverse hyperbolic sine of x.

### ATAN {#fn-atan}

`ATAN(x)`

Gives the angle, in radians, whose tangent is x, between −π/2 and π/2.

### ATAN2 {#fn-atan2}

`ATAN2(x, y)`

Gives the angle, in radians, of the point (x, y) from the x axis.

The angle lies between −π and π; x and y can’t both be 0.

### ATANH {#fn-atanh}

`ATANH(x)`

Gives the inverse hyperbolic tangent of x, for x between −1 and 1.

### BETA {#fn-beta}

`BETA(z, w)`

Gives the beta function of z and w.

### COS {#fn-cos}

`COS(x)`

Gives the cosine of the angle x, in radians.

x lies between −1.35E10 and 1.35E10.

### COSH {#fn-cosh}

`COSH(x)`

Gives the hyperbolic cosine of x.

### COTH {#fn-coth}

`COTH(x)`

Gives the hyperbolic cotangent of x, for x other than 0.

### CSCH {#fn-csch}

`CSCH(x)`

Gives the hyperbolic cosecant of x, for x other than 0.

### DECIMAL {#fn-decimal}

`DECIMAL(hex)`

Gives the number written in hexadecimal digits in the text.

Up to 8 digits; values from "80000000" on are negative.

### ERF {#fn-erf}

`ERF(lower, [upper])`

Gives the error function from 0 to lower, or from lower to upper.

### EXP {#fn-exp}

`EXP(x)`

Gives e raised to the power x.

x can be at most 709.

### FACT {#fn-fact}

`FACT(n)`

Gives the factorial of n: 1 × 2 × … × n.

n can be at most 170.

### GAMMA {#fn-gamma}

`GAMMA(x)`

Gives the gamma function of x.

### HEX {#fn-hex}

`HEX(x)`

Gives the whole number x written in hexadecimal digits.

Negative numbers give 8 digits. x lies between −2147483648 and 2147483647.

### INT {#fn-int}

`INT(x)`

Gives the whole-number part of x, dropping the fraction.

### LN {#fn-ln}

`LN(x)`

Gives the natural logarithm of x, for x above 0.

### LOG {#fn-log}

`LOG(x)`

Gives the base-10 logarithm of x, for x above 0.

### MOD {#fn-mod}

`MOD(x, y)`

Gives the remainder of x divided by y, with the sign of x.

### PI {#fn-pi}

`PI`

Gives π, 3.14159…

### RAND {#fn-rand}

`RAND`

Gives a random number from 0 up to 1, a new one each time the model is recalculated.

### ROUND {#fn-round}

`ROUND(x, n)`

Rounds x to n digits after the decimal point, or before it when n is negative.

Halves round away from zero. n lies between −100 and 100.

### ROUNDDOWN {#fn-rounddown}

`ROUNDDOWN(x, n, [type])`

Rounds x down to n digits after the decimal point, or before it when n is negative.

Negative numbers round away from zero, or toward it with type 1. n lies between −100 and 100.

### ROUNDUP {#fn-roundup}

`ROUNDUP(x, n, [type])`

Rounds x up to n digits after the decimal point, or before it when n is negative.

Negative numbers round toward zero, or away from it with type 1. n lies between −100 and 100.

### SECH {#fn-sech}

`SECH(x)`

Gives the hyperbolic secant of x.

### SIN {#fn-sin}

`SIN(x)`

Gives the sine of the angle x, in radians.

x lies between −1.35E10 and 1.35E10.

### SINH {#fn-sinh}

`SINH(x)`

Gives the hyperbolic sine of x.

### SQRT {#fn-sqrt}

`SQRT(x)`

Gives the square root of x, for x of 0 or more.

### TAN {#fn-tan}

`TAN(x)`

Gives the tangent of the angle x, in radians.

### TANH {#fn-tanh}

`TANH(x)`

Gives the hyperbolic tangent of x.

## Select functions {#select-functions}

### SELECT {#fn-select}

`SELECT(values, search, key, …)`

Finds a key in the search range and gives the value at the same position of the value range.

The key must match exactly one cell.

### SELECTAVG {#fn-selectavg}

`SELECTAVG(values, search, key, …)`

Gives the average of the values at the positions where the search range holds one of the keys.

Cells with text count as 0; blank cells are left out.

### SELECTCOUNT {#fn-selectcount}

`SELECTCOUNT(values, search, key, …)`

Gives the number of cells that aren’t blank at the positions where the search range holds one of the keys.

### SELECTMAX {#fn-selectmax}

`SELECTMAX(values, search, key, …)`

Gives the largest of the values at the positions where the search range holds one of the keys.

Cells with text count as 0; blank cells are left out.

### SELECTMIN {#fn-selectmin}

`SELECTMIN(values, search, key, …)`

Gives the smallest of the values at the positions where the search range holds one of the keys.

Cells with text count as 0; blank cells are left out.

### SELECTSTD {#fn-selectstd}

`SELECTSTD(values, search, key, …)`

Gives the standard deviation of the population of the values at the positions where the search range holds one of the keys.

Cells with text count as 0; blank cells are left out.

### SELECTSTDS {#fn-selectstds}

`SELECTSTDS(values, search, key, …)`

Gives the standard deviation of the sample of the values at the positions where the search range holds one of the keys.

Cells with text count as 0; blank cells are left out.

### SELECTSUM {#fn-selectsum}

`SELECTSUM(values, search, key, …)`

Adds up the values at the positions where the search range holds one of the keys.

Cells with text count as 0; blank cells are left out.

### SELECTVAR {#fn-selectvar}

`SELECTVAR(values, search, key, …)`

Gives the variance of the population of the values at the positions where the search range holds one of the keys.

Cells with text count as 0; blank cells are left out.

### SELECTVARS {#fn-selectvars}

`SELECTVARS(values, search, key, …)`

Gives the variance of the sample of the values at the positions where the search range holds one of the keys.

Cells with text count as 0; blank cells are left out.

## Special functions {#special-functions}

### CELLNAME {#fn-cellname}

`CELLNAME(category, …)`

Gives, as text, the names of the computed cell’s items in the named categories, joined by colons.

Category names are written as text, like "Region".

### CHOOSE {#fn-choose}

`CHOOSE(x, list)`

Gives the value at position x in the list, counting from 0: x = 0 gives the first value of the list.

### ERR {#fn-err}

`ERR`

Gives the value Error.

### GETCELL {#fn-getcell}

`GETCELL(worksheet, cellname)`

Gives the contents of the cell whose name is in the text, like "Sales:June".

An empty worksheet name ("") means this worksheet.

### INFO {#fn-info}

`INFO(attribute)`

Gives a fact about the program.

"release" gives its version, "osversion" the macOS version, "recalc" Automatic or Manual, "numfile" the number of worksheets of the model, "directory" the folder of the document.

### ITEMCOUNT {#fn-itemcount}

`ITEMCOUNT(name)`

Gives the number of members of the category or group whose name is in the text.

Only the top level counts; an item counts as 1.

### ITEMNAME {#fn-itemname}

`ITEMNAME(name, position)`

Gives the name of the member at a position, counting from 1, in the category or group whose name is in the text.

### LOOKUP {#fn-lookup}

`LOOKUP(key, search, values)`

Finds the key in a range sorted from low to high and gives the value at the same position of another range.

The last position not above the key is used.

### NA {#fn-na}

`NA`

Gives the value NA, for a value not available.

## Statistical functions {#statistical-functions}

### AVG {#fn-avg}

`AVG(list)`

Gives the average of the values in the list.

Cells with text count as 0; blank cells in a range are left out.

### BINOMIAL {#fn-binomial}

`BINOMIAL(trials, successes, p, [type])`

Gives the probability of a number of successes in a number of trials, each succeeding with probability p.

Type 0 (normal) gives exactly that many successes, 1 at most that many, 2 at least that many.

### CHIDIST {#fn-chidist}

`CHIDIST(x, df, [type])`

Gives the chi-square distribution with df degrees of freedom.

Type 0 (normal) gives the probability of a value above x; type 1 takes x as a probability and gives the value.

### COMBIN {#fn-combin}

`COMBIN(n, r)`

Gives the number of ways to choose r things out of n, in any order.

### COUNT {#fn-count}

`COUNT(list)`

Gives the number of cells in the list that aren’t blank.

### FDIST {#fn-fdist}

`FDIST(x, df1, df2, [type])`

Gives the F distribution with df1 and df2 degrees of freedom.

Type 0 (normal) gives the probability of a value above x; type 1 takes x as a probability and gives the value.

### MAX {#fn-max}

`MAX(list)`

Gives the largest value in the list.

Cells with text count as 0; blank cells in a range are left out.

### MEDIAN {#fn-median}

`MEDIAN(list)`

Gives the middle value of the list; for an even number of values, the average of the two in the middle.

Cells with text count as 0; blank cells in a range are left out.

### MIN {#fn-min}

`MIN(list)`

Gives the smallest value in the list.

Cells with text count as 0; blank cells in a range are left out.

### NORMAL {#fn-normal}

`NORMAL(x, [mean], [std], [type])`

Gives the normal distribution with the mean and standard deviation (0 and 1 when left out).

Type 0 (normal) gives the probability of a value up to x; type 1 takes x as a probability and gives the value.

### PERMUT {#fn-permut}

`PERMUT(n, r)`

Gives the number of ways to arrange r things out of n, order counting.

### PUREAVG {#fn-pureavg}

`PUREAVG(list)`

Gives the average of the values in the list, leaving out cells with text and blank cells.

### PURECOUNT {#fn-purecount}

`PURECOUNT(list)`

Gives the number of cells in the list holding a number, Error or NA.

### PUREMAX {#fn-puremax}

`PUREMAX(list)`

Gives the largest value in the list, leaving out cells with text and blank cells.

### PUREMIN {#fn-puremin}

`PUREMIN(list)`

Gives the smallest value in the list, leaving out cells with text and blank cells.

### PURESTD {#fn-purestd}

`PURESTD(list)`

Gives the standard deviation of the population in the list, leaving out cells with text and blank cells.

### PURESTDS {#fn-purestds}

`PURESTDS(list)`

Gives the standard deviation of the sample in the list, leaving out cells with text and blank cells.

### PUREVAR {#fn-purevar}

`PUREVAR(list)`

Gives the variance of the population in the list, leaving out cells with text and blank cells.

### PUREVARS {#fn-purevars}

`PUREVARS(list)`

Gives the variance of the sample in the list, leaving out cells with text and blank cells.

### RANK {#fn-rank}

`RANK(x, range, [order])`

Gives the position of x among the values of a range.

Order 0 (normal) counts from the largest, 1 from the smallest; equal values share a position. x must be one of the values, and every cell of the range must hold a number.

### SKEWNESS {#fn-skewness}

`SKEWNESS(range, [type])`

Gives how lopsided the values of a range are around their average.

Type 0 (normal) is for a population, type 1 for a sample; fewer than three values give NA.

### STD {#fn-std}

`STD(list)`

Gives the standard deviation of the population in the list.

Cells with text count as 0; blank cells in a range are left out.

### STDS {#fn-stds}

`STDS(list)`

Gives the standard deviation of the sample in the list.

Cells with text count as 0; blank cells in a range are left out.

### SUM {#fn-sum}

`SUM(list)`

Adds up the values in the list.

Cells with text count as 0; blank cells in a range are left out.

### SUMPRODUCT {#fn-sumproduct}

`SUMPRODUCT(list)`

Multiplies the cells of ranges of the same shape position by position and adds up the products.

Cells with text and blank cells count as 0.

### SUMSQ {#fn-sumsq}

`SUMSQ(list)`

Adds up the squares of the values in the list.

Cells with text count as 0; blank cells in a range are left out.

### TDIST {#fn-tdist}

`TDIST(x, df, [type], [tails])`

Gives Student’s t distribution with df degrees of freedom.

Type 0 (normal) gives the probability of a value beyond x; type 1 takes x as a probability and gives the value. Tails is 1 or 2 (normal).

### VAR {#fn-var}

`VAR(list)`

Gives the variance of the population in the list.

Cells with text count as 0; blank cells in a range are left out.

### VARS {#fn-vars}

`VARS(list)`

Gives the variance of the sample in the list.

Cells with text count as 0; blank cells in a range are left out.

## String functions {#string-functions}

### CHAR {#fn-char}

`CHAR(x)`

Gives the character with the code x.

### CODE {#fn-code}

`CODE(string)`

Gives the code of the first character of the text.

### EXACT {#fn-exact}

`EXACT(string1, string2)`

Gives 1 when two texts are exactly the same, capitals, accents and spaces included, and 0 otherwise.

### FIND {#fn-find}

`FIND(search, lookup, start)`

Gives the position of the first search text in the lookup text, looking from position start.

Positions count from 0; capitals matter.

### LEFT {#fn-left}

`LEFT(string, n)`

Gives the first n characters of the text.

### LENGTH {#fn-length}

`LENGTH(string)`

Gives the number of characters in the text.

### LOWER {#fn-lower}

`LOWER(string)`

Gives the text in lowercase letters.

### MID {#fn-mid}

`MID(string, start, n)`

Gives n characters of the text from position start, counting from 0.

### N {#fn-n}

`N(range)`

Gives the number in the first cell of a range, or 0 when it holds text or is blank.

### PROPER {#fn-proper}

`PROPER(string)`

Gives the text with the first letter of each word capitalized and the rest in lowercase.

### REPEAT {#fn-repeat}

`REPEAT(string, n)`

Gives the text repeated n times.

### REPLACE {#fn-replace}

`REPLACE(original, start, n, new)`

Replaces n characters of the original text from position start, counting from 0, with the new text.

### RIGHT {#fn-right}

`RIGHT(string, n)`

Gives the last n characters of the text.

### S {#fn-s}

`S(range)`

Gives the text in the first cell of a range, or empty text when it holds a number or is blank.

### STRING {#fn-string}

`STRING(x, n)`

Gives the number x as text with n digits after the decimal point (0 to 15).

### TRIM {#fn-trim}

`TRIM(string)`

Gives the text without spaces at the start and end and with single spaces between words.

### UPPER {#fn-upper}

`UPPER(string)`

Gives the text in capital letters.

### VALUE {#fn-value}

`VALUE(string)`

Gives the number written in the text, like "$32.85", "85%" or "45 7/8".

Empty text gives 0.
