/*------------------------------------------------------------------------------
Title:   Gendered Returns to Further Training: Can Non-Formal Training Help
         Close the Gender Pay Gap?
Journal: European Sociological Review
Authors: Marco Seegers and Martin Ehlert

Replication package: Merge imputations and construct cumulative training measures
Data:    NEPS, Starting Cohort 6 (Adults), Scientific Use File 16.0.0
         DOI: https://doi.org/10.5157/NEPS:SC6:16.0.0
Software: Stata 18

Inputs:  master_sample.dta and the 20 imputed course datasets produced
         by the imputation script (matching the original seed order).
Outputs: imp_FurtherEdu_collapse_splink.dta and Analysis_data.dta.
The final file contains 40,596 person-wave records per imputation,
including the original (m = 0) dataset.
------------------------------------------------------------------------------*/

version 18
clear
set more off

// -----------------------------------------------------------------------------
**# 1. Aggregate each imputation to person-wave level
// -----------------------------------------------------------------------------

local flist ""
local mi = 1

foreach myseed in 10000 10200 10400 10600 10800 11000 11200 11400 11600 11800 ///
    12000 12200 12400 12600 12800 13000 20000 30000 30200 30400 {

    use "$DATANEU/imp_FurtherEducation1_inc_`myseed'.dta", clear

    mi unset

    keep if mi_m == 1

    * Use only spCourses, which links training to life-course spells.

    keep if tx28200 == 35

    gen jr = tx28203 if jobrelated_g == 1
    gen private = tx28203 if jobrelated_g == 0
    gen jr_comp = tx28203 if jobrelated_g == 1 & compulsory == 1
    gen jr_vol = tx28203 if jobrelated_g == 1 & compulsory == 0
    gen jr_comp_emp = tx28203 if jobrelated_g == 1 & compulsory == 1 & compulsory_emp == 1
    gen jr_comp_oth = tx28203 if jobrelated_g == 1 & compulsory == 1 & compulsory_emp == 0
    gen cs =  tx28203 if jobrelated_g == 1 & firmsponsored == 1
    gen cs_vol =  tx28203 if jobrelated_g == 1 & firmsponsored == 1 & compulsory == 0
    gen cs_comp =  tx28203 if jobrelated_g == 1 & firmsponsored == 1 & compulsory == 1
    gen cs_comp_emp =  tx28203 if jobrelated_g == 1 & firmsponsored == 1 & compulsory == 1 & compulsory_emp == 1
    gen cs_comp_oth =  tx28203 if jobrelated_g == 1 & firmsponsored == 1 & compulsory == 1 & compulsory_emp == 0
    gen ind =  tx28203 if jobrelated_g == 1 & firmsponsored == 0
    gen ind_vol =  tx28203 if jobrelated_g == 1 & firmsponsored == 0 & compulsory == 0
    gen ind_comp =  tx28203 if jobrelated_g == 1 & firmsponsored == 0 & compulsory == 1

    * Aggregate course durations within person, wave and spell.
    foreach var of varlist jr private jr_comp jr_vol jr_comp_emp jr_comp_oth cs ///
        cs_vol cs_comp cs_comp_emp cs_comp_oth ind ind_vol ind_comp {
        bys ID_t wave splink: egen total_`var' = total(`var')
        drop `var'
        ren total_`var' `var'
    }

    keep ID_t wave splink jr private jr_comp jr_vol jr_comp_emp jr_comp_oth cs ///
        cs_vol cs_comp cs_comp_emp cs_comp_oth ind ind_vol ind_comp

    bys ID_t wave splink: keep if _n == 1

    * Reshape spells to wide format, retaining the original spell ordering.
    bys ID_t wave (splink): gen n = _n

    reshape wide jr private jr_comp jr_vol jr_comp_emp jr_comp_oth cs ///
        cs_vol cs_comp cs_comp_emp cs_comp_oth ind ind_vol ind_comp splink, i(ID_t wave) j(n)

    rename *1 *

    gen mi = `mi++'

    tempfile temp`myseed'

    save `temp`myseed'', replace

    local flist `flist' `temp`myseed''

}
clear

append using `flist'

sort mi ID_t wave

save "$DATANEU/imp_FurtherEdu_collapse_splink.dta", replace

// -----------------------------------------------------------------------------
**# 2. Merge course hours with the analytical sample
// -----------------------------------------------------------------------------

use "$DATANEU/master_sample.dta", clear // 40,596 observations

* Create one original and 20 imputed copies of the person-wave sample.

gen mi = 0

local flist ""

forval x = 1/20 {
    preserve
    replace mi = `x'
    tempfile temp`x'
    save `temp`x''
    local flist `flist' `temp`x''
    restore
}

append using `flist'

* Attach imputed training hours by person, wave and imputation.

merge 1:1 mi ID_t wave using "$DATANEU/imp_FurtherEdu_collapse_splink.dta", ///
    keepusing(jr cs cs_vol cs_comp_emp cs_comp_oth ind_vol) nogen keep(master match)

* Define the six training measures used in the analysis.

local trainvars jr cs cs_vol cs_comp_emp cs_comp_oth ind_vol

* Replace missing training hours with zero.

recode `trainvars' (.=0)

* Create participation indicators.

foreach var of local trainvars {
    gen wb_`var' = `var' > 0
}

* Retain period-specific training hours for descriptive analyses.

foreach var of local trainvars {
    gen desc_`var' = `var'
}

// -----------------------------------------------------------------------------
**# 3. Construct cumulative training exposure
// -----------------------------------------------------------------------------

* Within each person and imputation, set the first observed wave to zero and accumulate hours.

bys ID_t mi (wave): gen no = _n

foreach var of local trainvars {
    replace `var' = 0 if no == 1
    bys ID_t mi (wave): gen sum_`var' = sum(`var')
    replace sum_`var' = round(sum_`var')
}

drop no

* Set derived training measures to missing in the original (m = 0) dataset.

foreach var of varlist ///
    wb_jr wb_cs wb_cs_vol wb_cs_comp_emp wb_cs_comp_oth wb_ind_vol ///
    desc_jr desc_cs desc_cs_vol desc_cs_comp_emp desc_cs_comp_oth desc_ind_vol ///
    sum_jr sum_cs sum_cs_vol sum_cs_comp_emp sum_cs_comp_oth sum_ind_vol {

    replace `var' = . if mi == 0
}

// -----------------------------------------------------------------------------
**# 4. Construct quantile-based accumulation categories
// -----------------------------------------------------------------------------

capture program drop make_cat_quantiles
program define make_cat_quantiles

    syntax varname, GEN(name) NQ(integer) LABEL(string)

    tempvar q min max

    capture drop `gen'
    gen `gen' = .

    replace `gen' = 0 if `varlist' == 0

* Create quantile categories among positive hours, leaving zero separate.

    xtile `q' = `varlist' if `varlist' > 0 & !mi(`varlist'), nq(`nq')

    replace `gen' = `q' if `varlist' > 0 & !mi(`varlist')

* Obtain observed category limits and use them as value labels.

    bys `q': egen `min' = min(`varlist') if `varlist' > 0 & !mi(`varlist')
    bys `q': egen `max' = max(`varlist') if `varlist' > 0 & !mi(`varlist')

    local lblname `gen'_lbl
    capture label drop `lblname'
    label define `lblname' 0 "0"

    levelsof `q', local(levels)
    local nlev : word count `levels'

    local i = 0

    foreach l of local levels {

        local ++i

        quietly summarize `min' if `q' == `l', meanonly
        local lo = r(min)

        quietly summarize `max' if `q' == `l', meanonly
        local hi = r(max)

        if `i' < `nlev' {
            if `lo' == `hi' {
                label define `lblname' `l' "Q`i': `lo'", add
            }
            else {
                label define `lblname' `l' "Q`i': `lo'-`hi'", add
            }
        }
        else {
            label define `lblname' `l' "Q`i': `lo'+", add
        }
    }

    label values `gen' `lblname'
    label variable `gen' "`label'"

end

* Apply four or three positive categories, depending on training type.

make_cat_quantiles sum_jr, ///
    gen(cat_jr) ///
    nq(4) ///
    label("Categorised cumulative job-related training duration")

make_cat_quantiles sum_cs, ///
    gen(cat_cs) ///
    nq(4) ///
    label("Categorised cumulative OJT training duration")

make_cat_quantiles sum_cs_vol, ///
    gen(cat_cs_vol) ///
    nq(4) ///
    label("Categorised cumulative voluntary OJT training duration")

make_cat_quantiles sum_cs_comp_emp, ///
    gen(cat_cs_comp_emp) ///
    nq(4) ///
    label("Categorised cumulative employer-mandated OJT training duration")

make_cat_quantiles sum_cs_comp_oth, ///
    gen(cat_cs_comp_oth) ///
    nq(3) ///
    label("Categorised cumulative statutory OJT training duration")

make_cat_quantiles sum_ind_vol, ///
    gen(cat_ind_vol) ///
    nq(3) ///
    label("Categorised cumulative OFT training duration")

// -----------------------------------------------------------------------------
**# 5. Harmonise training variable names
// -----------------------------------------------------------------------------

* Rename employer-supported training to OJT.

rename *_cs *_OJT
rename *_cs_* *_OJT_*

* Rename individually organised voluntary training to OFT.

rename *_ind_vol *_OFT

// -----------------------------------------------------------------------------
**# 6. Save the final analysis dataset
// -----------------------------------------------------------------------------

save "$DATANEU/Analysis_data.dta", replace // Final dataset: 852,516 observations
