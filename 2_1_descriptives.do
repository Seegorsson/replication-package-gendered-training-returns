/*------------------------------------------------------------------------------
Title:   Gendered Returns to Further Training: Can Non-Formal Training Help
         Close the Gender Pay Gap?
Journal: European Sociological Review
Authors: Marco Seegers and Martin Ehlert

Replication package: Descriptive analyses
Outputs: Table S1 and Figures S1-S6 (Online Supplement)
Data:    NEPS, Starting Cohort 6 (Adults), Scientific Use File 16.0.0
         DOI: https://doi.org/10.5157/NEPS:SC6:16.0.0

All descriptives are unweighted and use the first imputed dataset (m = 1),
as in the original analysis. The unit of observation is the person-wave.
------------------------------------------------------------------------------*/

version 18.0

* Check required user-written commands without installing them automatically.
foreach cmd in estpost esttab grc1leg {
    capture which `cmd'
    if _rc {
        display as error "Required Stata command not installed: `cmd'"
        exit 199
    }
}

* Load the final multiply imputed analysis dataset.
use "$DATANEU/Analysis_data.dta", clear
mi import flong, m(mi) id(ID_t wave) imp(wb_* desc_* sum_* cat_*) clear
mi xtset ID_t wave

* Extract the first imputation for descriptive analyses.
mi extract 1, clear
xtset ID_t wave
assert _N == 40596
assert inlist(female, 0, 1)

// -----------------------------------------------------------------------------
**# Table S1: Summary statistics
// -----------------------------------------------------------------------------

* Panel structure and gender composition
xtdesc
xttab female

* Inspect distributions of variables used in the descriptive table
sum log_hourly_income_actual ///
    sum_jr sum_OJT_vol sum_OJT_comp_emp sum_OFT ///
    wave lfixed_term lpublic_sector lhhsize lchildhh14_number loccseg /// categorical
    lmonthly_hours_actual age ltenure lemp_exp lyrsedu, d   // continuous

* Create indicator variables for categorical variables.
* tabulate, generate() numbers indicators in ascending order of observed values.
foreach var of varlist wave lfixed_term lpublic_sector lhhsize lchildhh14_number loccseg lovertime {
    tab `var', gen(`var'_)
}

* Express the categorical indicators on a 0-100 scale so that their means
* can be read as percentages.
foreach var of varlist ///
    wave_1-wave_14 lfixed_term_2 lpublic_sector_2 lhhsize_1-lhhsize_5 lchildhh14_number_1-lchildhh14_number_4 loccseg_1-loccseg_9 lovertime_1-lovertime_4 {
    replace `var' = `var' * 100
}

* Outcome and key independent variables
label variable log_hourly_income_actual "Log gross hourly wage (in €)"

label variable sum_jr           "Job-related training (accum. hours)"
label variable sum_OJT          "OJT (accum. hours)"
label variable sum_OJT_vol      "Voluntary OJT (accum. hours)"
label variable sum_OJT_comp_emp "Employer-mandated OJT (accum. hours)"
label variable sum_OFT          "OFT (accum. hours)"

* Context and control variables: categorical
* Survey waves (2010/11-2023/24)
label variable wave_1 "Wave 2010/2011"
label variable wave_2 "Wave 2011/2012"
label variable wave_3 "Wave 2012/2013"
label variable wave_4 "Wave 2013/2014"
label variable wave_5 "Wave 2014/2015"
label variable wave_6 "Wave 2015/2016"
label variable wave_7 "Wave 2016/2017"
label variable wave_8 "Wave 2017/2018"
label variable wave_9 "Wave 2018/2019"
label variable wave_10 "Wave 2019/2020"
label variable wave_11 "Wave 2020/2021"
label variable wave_12 "Wave 2021/2022"
label variable wave_13 "Wave 2022/2023"
label variable wave_14 "Wave 2023/2024"

label define en1871ext1 ///
           1 "2007/08" ///
           2 "2009/10" ///
           3 "2010/11" ///
           4 "2011/12" ///
           5 "2012/13" ///
           6 "2013/14" ///
           7 "2014/15" ///
           8 "2015/16" ///
           9 "2016/17" ///
          10 "2017/18" ///
          11 "2018/19" ///
          12 "2019/20" ///
          13 "2020/21" ///
          14 "2021/22" ///
          15 "2022/23" ///
          16 "2023/24", modify

* Temporary contract (the original indicator is scaled to 0/100)
label variable lfixed_term_2 "Type of contract (1=temporary)"

* Public sector (the original indicator is scaled to 0/100)
label variable lpublic_sector_2 "Private/Public sector (1=public)"

* Household size
label variable lhhsize_1 "1 person household"
label variable lhhsize_2 "2 person household"
label variable lhhsize_3 "3 person household"
label variable lhhsize_4 "4 person household"
label variable lhhsize_5 "5+ person household"

* Number of children under 14 in the household
label variable lchildhh14_number_1 "No Child < 14 in HH"
label variable lchildhh14_number_2 "1 Children < 14 in HH"
label variable lchildhh14_number_3 "2 Children < 14 in HH"
label variable lchildhh14_number_4 ">=3 Children < 14 in HH"

* Occupations
label variable loccseg_1 "Manufacturing occ."
label variable loccseg_2 "Other production occ."
label variable loccseg_3 "Health occ."
label variable loccseg_4 "Social & cultural service occ."
label variable loccseg_5 "Management & organisational occ."
label variable loccseg_6 "Business services occ."
label variable loccseg_7 "IT & science-related service occ."
label variable loccseg_8 "Sales & other service occ."
label variable loccseg_9 "Traffic/logistics occ."

* Overtime
label variable lovertime_1 "Overtime: no"
label variable lovertime_2 "Overtime: yes, compensated: paid leave"
label variable lovertime_3 "Overtime: yes, compensated: (partly) paid"
label variable lovertime_4 "Overtime: yes, not compensated"

* Context and control variables: continuous
label variable lmonthly_hours_actual "Monthly working hours"
label variable age           "Age"
label variable ltenure       "Job tenure (months)"
label variable lemp_exp      "Work experience (months)"
label variable lyrsedu       "Years of education"

* Categorical indicators to be included in Table S1
local categorical_dummies ///
    wave_1 wave_2 wave_3 wave_4 wave_5 wave_6 wave_7 wave_8 wave_9 wave_10 wave_11 wave_12 wave_13 wave_14 ///
    lfixed_term_2 lpublic_sector_2 ///
    lovertime_1 lovertime_2 lovertime_3 lovertime_4 ///
    lhhsize_1 lhhsize_2 lhhsize_3 lhhsize_4 lhhsize_5 ///
    lchildhh14_number_1 lchildhh14_number_2 lchildhh14_number_3 lchildhh14_number_4 ///
    loccseg_1 loccseg_2 loccseg_3 loccseg_4 loccseg_5 loccseg_6 loccseg_7 loccseg_8 loccseg_9

* List of continuous variables and percentage-scaled categorical indicators
local vars log_hourly_income_actual ///
    sum_jr sum_OJT_vol sum_OJT_comp_emp sum_OFT ///
    lmonthly_hours_actual age ltenure lemp_exp lyrsedu ///
    `categorical_dummies'

* Summary statistics for men
capture estimates drop Men
estpost summarize `vars' if female == 0
estimates store Men

* Summary statistics for women
capture estimates drop Women
estpost summarize `vars' if female == 1
estimates store Women

* Export Table S1 as an editable RTF file
esttab Men Women using "$OUTPUT/Table_S1.rtf", ///
    title("Table S1: Summary Statistics") ///
    cells("mean(fmt(1)) sd(fmt(1)) min(fmt(0)) max(fmt(0))") ///
    label nonumber ///
    collabels("Mean" "SD" "Min" "Max") ///
    mtitles("Male" "Female") ///
    replace

// -----------------------------------------------------------------------------
**# Common graph settings
// -----------------------------------------------------------------------------

* General style
local bg_graph      "graphregion(color(white))"
local bg_plot       "plotregion(color(white))"

* Line style by gender
local line_women    "lpattern(solid) lwidth(medthick)"
local line_men      "lpattern(dash)  lwidth(medthick)"

* Axis labels
local xlab_wave     ///
    `"xlabel(3  "2010/11" 4  "2011/12" 5  "2012/13" 6  "2013/14" 7  "2014/15" 8  "2015/16" 9  "2016/17" 10 "2017/18" 11 "2018/19" 12 "2019/20" 13 "2020/21" 14 "2021/22" 15 "2022/23" 16 "2023/24", labsize(vsmall) angle(45))"'

local ylab_std      "ylabel(, labsize(small) angle(horizontal))"

* Titles
local xtitle_wave   `"xtitle("Panel wave", size(small))"'
local ytitle_wage   `"ytitle("Gross hourly wage (€)", size(small))"'
local ytitle_part   `"ytitle("Participation rate", size(small))"'
local ytitle_dur    `"ytitle("Duration (hours)", size(small))"'

* Legend
local legend_gender ///
    `"legend(order(1 "Women" 2 "Men") rows(1) size(vsmall) region(lcolor(none)) position(6))"'

* Bar colors
local bar1 "bar(1, lcolor(black) fcolor(gs12))"
local bar2 "bar(2, lcolor(black) fcolor(gs10))"
local bar3 "bar(3, lcolor(black) fcolor(gs8))"
local bar4 "bar(4, lcolor(black) fcolor(gs6))"

// -----------------------------------------------------------------------------
**# Figure S1: Gross hourly wages by gender over panel waves
// -----------------------------------------------------------------------------
preserve

* Calculate the mean gross hourly wage by panel wave and gender.
local wagevar hourly_income_actual

collapse (mean) `wagevar', by(wave female)
sort female wave

mean `wagevar', over(wave female)

twoway ///
    (line `wagevar' wave if female == 1, ///
        `line_women' ///
        sort) ///
    (line `wagevar' wave if female == 0, ///
        `line_men' ///
        sort), ///
    `xlab_wave' ///
    `ylab_std' ///
    `xtitle_wave' ///
    `ytitle_wage' ///
    title("", size(medsmall)) ///
    subtitle("", size(small)) ///
    `legend_gender' ///
    `bg_graph' ///
    `bg_plot' ///
    name(Figure_S1, replace)

graph save Figure_S1 "$OUTPUT/Figure_S1.gph", replace
graph export "$OUTPUT/Figure_S1.eps", name(Figure_S1) replace
graph export "$OUTPUT/Figure_S1.png", name(Figure_S1) width(3000) replace

restore

// -----------------------------------------------------------------------------
**# Figure S2: Participation in further training by gender and training type
// -----------------------------------------------------------------------------

preserve

label define female_lab 0 "Men" 1 "Women", replace
label values female female_lab

* Restrict period-specific training hours to participants in each training type.
* These variables are also used in Figure S3.
capture drop desc_OJT_part
gen desc_OJT_part = desc_OJT if wb_OJT == 1

capture drop desc_OJT_vol_part
gen desc_OJT_vol_part = desc_OJT_vol if wb_OJT_vol == 1

capture drop desc_OJT_comp_emp_part
gen desc_OJT_comp_emp_part = desc_OJT_comp_emp if wb_OJT_comp_emp == 1

capture drop desc_OFT_part
gen desc_OFT_part = desc_OFT if wb_OFT == 1

graph bar ///
    (mean) wb_OJT ///
    (mean) wb_OJT_vol ///
    (mean) wb_OJT_comp_emp ///
    (mean) wb_OFT, ///
    over(female, label(labsize(small))) ///
    asyvars ///
    bargap(20) ///
    `bar1' `bar2' `bar3' `bar4' ///
    ylabel(0(.1).4, format(%3.1f) labsize(small) angle(horizontal)) ///
    yscale(range(0 .4)) ///
    blabel(total, format(%9.2f) size(vsmall)) ///
    `bg_graph' ///
    `bg_plot' ///
    `ytitle_part' ///
    title("", size(medsmall)) ///
    subtitle("", size(small)) ///
    legend(order(1 "OJT" 2 "Voluntary OJT" 3 "Employer-mandated OJT" 4 "Off-the-job") ///
           rows(1) size(vsmall) region(lcolor(none)) position(6)) ///
    name(Figure_S2, replace)

graph save Figure_S2 "$OUTPUT/Figure_S2.gph", replace
graph export "$OUTPUT/Figure_S2.eps", name(Figure_S2) replace
graph export "$OUTPUT/Figure_S2.png", name(Figure_S2) width(3200) replace

// -----------------------------------------------------------------------------
**# Figure S3: Mean duration of further training among participants by gender
// -----------------------------------------------------------------------------

graph bar ///
    (mean) desc_OJT_part ///
    (mean) desc_OJT_vol_part ///
    (mean) desc_OJT_comp_emp_part ///
    (mean) desc_OFT_part, ///
    over(female, label(labsize(small))) ///
    asyvars ///
    bargap(20) ///
    `bar1' `bar2' `bar3' `bar4' ///
    ylabel(0(10)40, format(%3.0f) labsize(small) angle(horizontal)) ///
    yscale(range(0 40)) ///
    blabel(total, format(%9.1f) size(vsmall)) ///
    `bg_graph' ///
    `bg_plot' ///
    `ytitle_dur' ///
    title("", size(medsmall)) ///
    subtitle("", size(small)) ///
    legend(order(1 "OJT" 2 "Voluntary OJT" 3 "Employer-mandated OJT" 4 "Off-the-job") ///
           rows(1) size(vsmall) region(lcolor(none)) position(6)) ///
    name(Figure_S3, replace)

graph save Figure_S3 "$OUTPUT/Figure_S3.gph", replace
graph export "$OUTPUT/Figure_S3.eps", name(Figure_S3) replace
graph export "$OUTPUT/Figure_S3.png", name(Figure_S3) width(3200) replace

restore

// -----------------------------------------------------------------------------
**# Figure S4: Trends in accumulated training hours by type of training and gender
// -----------------------------------------------------------------------------
* Calculate the mean accumulated training hours by wave and gender.
local vars sum_jr sum_OJT_vol sum_OJT_comp_emp sum_OFT

foreach var of local vars {

    preserve

    collapse (mean) `var', by(wave female)
    sort female wave

    mean `var', over(wave female)

    local title ""
    if "`var'" == "sum_jr"           local title "Job-related training"
    if "`var'" == "sum_OJT_vol"      local title "Voluntary OJT"
    if "`var'" == "sum_OJT_comp_emp" local title "Employer-mandated OJT"
    if "`var'" == "sum_OFT"          local title "OFT"

    local legopt "legend(off)"
    if "`var'" == "sum_jr" {
        local legopt `"`legend_gender'"'
    }

    twoway ///
        (line `var' wave if female == 1, ///
            `line_women' ///
            sort) ///
        (line `var' wave if female == 0, ///
            `line_men' ///
            sort), ///
        `xlab_wave' ///
        `ylab_std' ///
        xtitle("") ///
        ytitle("") ///
        title("`title'", size(medsmall)) ///
        `legopt' ///
        `bg_graph' ///
        `bg_plot' ///
        name(graph_`var', replace)

    restore
}

grc1leg ///
    graph_sum_OJT_vol ///
    graph_sum_OJT_comp_emp ///
    graph_sum_OFT, ///
    cols(1) ///
    `bg_graph' ///
    l1title("") ///
    b1title("") ///
    name(fig_training_dynamics_1, replace) ///
    ycommon

graph close graph_sum_OJT_vol
graph close graph_sum_OJT_comp_emp
graph close graph_sum_OFT

grc1leg ///
    graph_sum_jr ///
    fig_training_dynamics_1, ///
    cols(2) ///
    `bg_graph' ///
    l1title("Accumulated hours", size(medsmall)) ///
    b1title("", size(medsmall)) ///
    graphregion(color(white)) plotregion(color(white)) graphregion(margin(vsmall)) plotregion(margin(vsmall)) ///
    name(Figure_S4, replace)

graph save Figure_S4 "$OUTPUT/Figure_S4.gph", replace
graph export "$OUTPUT/Figure_S4.eps", name(Figure_S4) replace
graph export "$OUTPUT/Figure_S4.png", name(Figure_S4) width(3200) replace

graph close fig_training_dynamics_1 graph_sum_jr

// -----------------------------------------------------------------------------
**# Figure S5: Distribution of (log) gross hourly wages by gender
// -----------------------------------------------------------------------------
* Kernel density of untransformed gross hourly wages
twoway ///
    (kdensity hourly_income_actual if female == 0, ///
        lcolor(black) lpattern(solid) lwidth(medthin)) ///
    (kdensity hourly_income_actual if female == 1, ///
        lcolor(gs8) lpattern(dash) lwidth(medthin)), ///
    legend(order(1 "Men" 2 "Women") ///
        rows(1) size(vsmall) region(lcolor(none)) position(6)) ///
    xlabel(0(50)550, labsize(small)) ///
    ylabel(, labsize(small) angle(horizontal)) ///
    xtitle("Gross hourly wage (€)", size(small)) ///
    ytitle("Density", size(small)) ///
    title("Raw distribution", size(small)) ///
    graphregion(color(white)) plotregion(color(white)) graphregion(margin(vsmall)) plotregion(margin(vsmall)) ///
    name(wage_raw_gender, replace)

* Kernel density of log-transformed gross hourly wages
twoway ///
    (kdensity log_hourly_income_actual if female == 0, ///
        lcolor(black) lpattern(solid) lwidth(medthin)) ///
    (kdensity log_hourly_income_actual if female == 1, ///
        lcolor(gs8) lpattern(dash) lwidth(medthin)), ///
    legend(order(1 "Men" 2 "Women") ///
        rows(1) size(vsmall) region(lcolor(none)) position(6)) ///
    ylabel(, labsize(small) angle(horizontal)) ///
    xtitle("Log gross hourly wage", size(small)) ///
    ytitle("Density", size(small)) ///
    title("Log-transformed distribution", size(small)) ///
    graphregion(color(white)) plotregion(color(white)) graphregion(margin(vsmall)) plotregion(margin(vsmall)) ///
    name(wage_log_gender, replace)

graph combine wage_raw_gender wage_log_gender, ///
    cols(2) ///
    imargin(1 1 1 1) ///
    graphregion(color(white)) plotregion(color(white)) graphregion(margin(vsmall)) plotregion(margin(vsmall)) ///
    name(Figure_S5, replace)

graph save Figure_S5 "$OUTPUT/Figure_S5.gph", replace
graph export "$OUTPUT/Figure_S5.eps", name(Figure_S5) replace
graph export "$OUTPUT/Figure_S5.png", name(Figure_S5) width(3200) replace

graph close wage_*

// -----------------------------------------------------------------------------
**# Figure S6: Distribution of men and women across cumulative training categories for different training types
// -----------------------------------------------------------------------------
preserve

* Use the existing accumulation categories; no cutpoints are recalculated.
label define cat_4_lbl ///
    0 "0" ///
    1 "Q1" ///
    2 "Q2" ///
    3 "Q3" ///
    4 "Q4", replace
label values cat_jr cat_OJT_vol cat_OJT_comp_emp cat_4_lbl

label define cat_3_lbl ///
    0 "0" ///
    1 "Q1" ///
    2 "Q2" ///
    3 "Q3", replace
label values cat_OFT cat_3_lbl
assert inlist(cat_OFT, 0, 1, 2, 3) if !missing(cat_OFT)

label var cat_jr            "Job-related training"
label var cat_OJT_vol       "Voluntary OJT"
label var cat_OJT_comp_emp  "Employer-mandated OJT"
label var cat_OFT           "OFT"

foreach var of varlist cat_jr {

    local varlab : variable label `var'

    graph bar (count), ///
        over(female, label(labsize(vsmall) angle(45))) ///
        over(`var', label(labsize(vsmall))) ///
        blabel(total, format(%9.0fc) size(vsmall) position(outside)) ///
        `bar1' ///
        `bar2' ///
        graphregion(color(white)) ///
        plotregion(color(white)) ///
        ylabel(, labsize(small) angle(horizontal) nogrid) ///
        ytitle("Number of observations", size(small)) ///
        title("`varlab'", size(small)) ///
        legend(off) ///
        name(S6_`var', replace)
}

foreach var of varlist cat_OJT_vol cat_OJT_comp_emp cat_OFT {

    local varlab : variable label `var'

    graph hbar (count), ///
        over(female, label(labsize(vsmall))) ///
        over(`var', label(labsize(vsmall))) ///
        blabel(total, format(%9.0fc) size(vsmall) position(outside)) ///
        `bar1' ///
        `bar2' ///
        graphregion(color(white)) ///
        plotregion(color(white)) ///
        ylabel(, labsize(small) angle(horizontal) nogrid) ///
        ytitle("Number of observations", size(small)) ///
        title("`varlab'", size(small)) ///
        legend(off) ///
        name(S6_`var', replace)
}

graph combine S6_cat_OJT_vol S6_cat_OJT_comp_emp S6_cat_OFT, name(S6_comb, replace)

graph combine S6_cat_jr S6_comb, name(Figure_S6, replace)

graph save Figure_S6 "$OUTPUT/Figure_S6.gph", replace
graph export "$OUTPUT/Figure_S6.eps", name(Figure_S6) replace
graph export "$OUTPUT/Figure_S6.png", name(Figure_S6) width(3200) replace

graph close S6_*

restore
