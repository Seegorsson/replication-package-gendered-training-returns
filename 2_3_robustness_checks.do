/*------------------------------------------------------------------------------
Title:   Gendered Returns to Further Training: Can Non-Formal Training Help
         Close the Gender Pay Gap?
Journal: European Sociological Review
Authors: Marco Seegers and Martin Ehlert

Replication package: Additional analyses and robustness checks
Outputs: Figures 3 and 4 (main manuscript)
         Tables S5, S6 and S9; Figures S7-S9 (Online Supplement)
Data:    NEPS, Starting Cohort 6 (Adults), Scientific Use File 16.0.0
         DOI: https://doi.org/10.5157/NEPS:SC6:16.0.0
------------------------------------------------------------------------------*/

version 18.0

* Check required user-written commands without installing them automatically.
foreach cmd in esttab mimrgns outreg2 coefplot {
    capture which `cmd'
    if _rc {
        display as error "Required Stata command not installed: `cmd'"
        exit 199
    }
}

* Load the final multiply imputed data in the fully long (flong) structure.
use "$DATANEU/Analysis_data.dta", clear
mi import flong, m(mi) id(ID_t wave) imp(cat_*) clear
mi xtset ID_t wave

* Start with no previously stored estimation results.
estimates clear

* Controls: time
local controls_time ///
    c.age##c.age ///
    i.wave

* Controls: career dynamics
local controls_career ///
    c.ltenure##c.ltenure ///
    c.lemp_exp##c.lemp_exp

* Controls: employment characteristics
local controls_job ///
    c.lmonthly_hours_actual ///
    i.lfixed_term ///
    i.lpublic_sector ///
    i.loccseg ///
    i.lovertime

* For sector moderation, public sector is already part of the interaction.
local controls_job_sector ///
    c.lmonthly_hours_actual ///
    i.lfixed_term ///
    i.loccseg ///
    i.lovertime

* Robustness models without employment-related controls exclude job tenure
* but retain employment experience and its quadratic term.
local controls_career_nojob ///
    c.lemp_exp##c.lemp_exp

* Controls: demographics, household, and family context
* Verify the variable abbreviation in the original do-file.
unab child_control : lchildhh14
if "`child_control'" != "lchildhh14_number" {
    display as error "Check child-count control: original abbreviation resolves to `child_control'."
    exit 459
}
local controls_family ///
    c.lyrsedu ///
    i.lhhsize ///
    i.lchildhh14_number##i.female

// -----------------------------------------------------------------------------
**# Additional analysis 1: Heterogeneity by leadership position
// -----------------------------------------------------------------------------

* Model specification
local depvar       log_hourly_income_actual
local trainvar     cat_jr
local moderator    lleadership
local modelname    returns_lleadership
local marginsname  mar_lleadership

// -----------------------------------------------------------------------------
**# Estimate individual fixed-effects regression model
// -----------------------------------------------------------------------------

mi estimate, post: xtreg `depvar' ///
    i.`trainvar'##i.female##i.`moderator' ///
    `controls_time' ///
    `controls_career' ///
    `controls_job' ///
    `controls_family' ///
    , fe vce(cluster ID_t)

* Verify the analytical sample against the article and supplement.
assert e(N_mi)   == 40596
assert e(N_g_mi) == 6168
assert e(M_mi)   == 20

estimates store `modelname'
estimates save "$OUTPUT/`modelname'.ster", replace

* Export regression model
estimates restore `modelname'

outreg2 using "$OUTPUT/`modelname'", ///
    word replace label ///
    stats(coef se pval) ///
    alpha(0.001, 0.01, 0.05) ///
    symbol(***, **, *) ///
    dec(3)

// -----------------------------------------------------------------------------
**# Estimate AMEs by gender and leadership position
// -----------------------------------------------------------------------------

foreach num of numlist 0 1 {

    estimates restore `modelname'

    mimrgns `moderator' if female == `num', dydx(`trainvar') post cmdmargins

    estimates store `marginsname'_`num'
    estimates save "$OUTPUT/`marginsname'_`num'.ster", replace
}

// -----------------------------------------------------------------------------
**# Table S5: AMEs by gender and leadership position
// -----------------------------------------------------------------------------

foreach num of numlist 0 1 {

    local gender = cond(`num' == 0, "Male", "Female")
    local replaceopt = cond(`num' == 0, "replace", "")

    estimates restore `marginsname'_`num'

    outreg2 using "$OUTPUT/Table_S5", ///
        word `replaceopt' label ///
        ctitle("`gender'") ///
        stats(coef se pval) ///
        alpha(0.001, 0.01, 0.05) ///
        symbol(***, **, *) ///
        dec(3)
}

// -----------------------------------------------------------------------------
**# Figure 3: AMEs by gender and leadership position
// -----------------------------------------------------------------------------

coefplot   (`marginsname'_0, msymbol(O) mcolor(gs11) msize(small) ciopts(lcolor(gs11) lwidth(vthin))), bylabel(Male) ///
    ||     (`marginsname'_1, msymbol(O) mcolor(gs11) msize(small) ciopts(lcolor(gs11) lwidth(vthin))), bylabel(Female) ///
    ||     , transform(* = min(max((exp(@)-1),-0.08),0.08)) ///
           keep(*.`trainvar':*.`moderator') ///
           eqlabels("Q1: 1–17" "Q2: 18–40" "Q3: 41–90" "Q4: 91+") ///
           coeflabels( ///
                1.`trainvar':0.`moderator' = "No leadership" ///
                1.`trainvar':1.`moderator' = "Leadership" ///
                2.`trainvar':0.`moderator' = "No leadership" ///
                2.`trainvar':1.`moderator' = "Leadership" ///
                3.`trainvar':0.`moderator' = "No leadership" ///
                3.`trainvar':1.`moderator' = "Leadership" ///
                4.`trainvar':0.`moderator' = "No leadership" ///
                4.`trainvar':1.`moderator' = "Leadership" ///
           ) ///
           xline(0, lcolor(black) lp(solid) lwidth(vthin)) ///
           graphregion(color(white)) ///
           plotregion(color(white)) ///
           bgcolor(white) ///
           graphregion(margin(small)) ///
           plotregion(margin(small)) ///
           xlabel(-0.08 "-0.08" -0.04 "-0.04" 0 "0" 0.04 "0.04" 0.08 "0.08", labsize(small) format(%4.2f)) ///
           xlabel(, labsize(vsmall) nogrid) ///
           ylabel(, labsize(vsmall) nogrid) ///
           xtitle("AME on gross hourly wages", size(small)) ///
           grid(none) ///
           nokey ///
           mlabel(cond(@pval<.05, string(@b,"%9.3f") + cond(@pval<.001,"***",cond(@pval<.01,"**","*")), "")) ///
           mlabs(vsmall) ///
           mlabp(1) ///
           mlabg(*.3) ///
           legend(off) ///
           name(Figure_3, replace)

graph save Figure_3 "$OUTPUT/Figure_3.gph", replace
graph export "$OUTPUT/Figure_3.eps", name(Figure_3) replace
graph export "$OUTPUT/Figure_3.png", name(Figure_3) width(3000) replace

**# Additional analysis 2: Heterogeneity by sector
// -----------------------------------------------------------------------------

label define en177 0 "Private" 1 "Public", modify
label values lpublic_sector en177

* Model specification
local depvar       log_hourly_income_actual
local trainvar     cat_jr
local moderator    lpublic_sector
local modelname    returns_lpublic_sector
local marginsname  mar_lpublic_sector

// -----------------------------------------------------------------------------
**# Estimate individual fixed-effects regression model
// -----------------------------------------------------------------------------

mi estimate, post: xtreg `depvar' ///
    i.`trainvar'##i.female##i.`moderator' ///
    `controls_time' ///
    `controls_career' ///
    `controls_job_sector' ///
    `controls_family' ///
    , fe vce(cluster ID_t)

* Verify the analytical sample against the article and supplement.
assert e(N_mi)   == 40596
assert e(N_g_mi) == 6168
assert e(M_mi)   == 20

estimates store `modelname'
estimates save "$OUTPUT/`modelname'.ster", replace

* Export regression model
estimates restore `modelname'

outreg2 using "$OUTPUT/`modelname'", ///
    word replace label ///
    stats(coef se pval) ///
    alpha(0.001, 0.01, 0.05) ///
    symbol(***, **, *) ///
    dec(3)

// -----------------------------------------------------------------------------
**# Estimate AMEs by gender and sector
// -----------------------------------------------------------------------------

foreach num of numlist 0 1 {

    estimates restore `modelname'

    mimrgns `moderator' if female == `num', dydx(`trainvar') post cmdmargins

    estimates store `marginsname'_`num'
    estimates save "$OUTPUT/`marginsname'_`num'.ster", replace
}

// -----------------------------------------------------------------------------
**# Table S6: AMEs by gender and sector
// -----------------------------------------------------------------------------

foreach num of numlist 0 1 {

    local gender = cond(`num' == 0, "Male", "Female")
    local replaceopt = cond(`num' == 0, "replace", "")

    estimates restore `marginsname'_`num'

    outreg2 using "$OUTPUT/Table_S6", ///
        word `replaceopt' label ///
        ctitle("`gender'") ///
        stats(coef se pval) ///
        alpha(0.001, 0.01, 0.05) ///
        symbol(***, **, *) ///
        dec(3)
}

// -----------------------------------------------------------------------------
**# Figure 4: AMEs by gender and sector
// -----------------------------------------------------------------------------

coefplot   (`marginsname'_0, ///
                msymbol(O) ///
                mcolor(gs11) ///
                msize(small) ///
                ciopts(lcolor(gs11) lwidth(vthin))), ///
                bylabel(Male) ///
    ||     (`marginsname'_1, ///
                msymbol(O) ///
                mcolor(gs11) ///
                msize(small) ///
                ciopts(lcolor(gs11) lwidth(vthin))), ///
                bylabel(Female) ///
    ||     , transform(* = min(max((exp(@)-1),-0.08),0.08)) ///
           keep(*.`trainvar':*.`moderator') ///
           eqlabels("Q1: 1–17" "Q2: 18–40" "Q3: 41–90" "Q4: 91+") ///
           coeflabels( ///
                1.`trainvar':0.`moderator' = "Private" ///
                1.`trainvar':1.`moderator' = "Public" ///
                2.`trainvar':0.`moderator' = "Private" ///
                2.`trainvar':1.`moderator' = "Public" ///
                3.`trainvar':0.`moderator' = "Private" ///
                3.`trainvar':1.`moderator' = "Public" ///
                4.`trainvar':0.`moderator' = "Private" ///
                4.`trainvar':1.`moderator' = "Public" ///
           ) ///
           xline(0, lcolor(black) lp(solid) lwidth(vthin)) ///
           graphregion(color(white)) ///
           plotregion(color(white)) ///
           bgcolor(white) ///
           graphregion(margin(small)) ///
           plotregion(margin(small)) ///
           xlabel(-0.08 "-0.08" -0.04 "-0.04" 0 "0" 0.04 "0.04" 0.08 "0.08", labsize(small) format(%4.2f)) ///
           xlabel(, labsize(vsmall) nogrid) ///
           ylabel(, labsize(vsmall) nogrid) ///
           xtitle("AME on gross hourly wages", size(small)) ///
           grid(none) ///
           nokey ///
           mlabel(cond(@pval<.05, string(@b,"%9.3f") + cond(@pval<.001,"***",cond(@pval<.01,"**","*")), "")) ///
           mlabs(vsmall) ///
           mlabp(1) ///
           mlabg(*.3) ///
           legend(off) ///
           name(Figure_4, replace)

graph save Figure_4 "$OUTPUT/Figure_4.gph", replace
graph export "$OUTPUT/Figure_4.eps", name(Figure_4) replace
graph export "$OUTPUT/Figure_4.png", name(Figure_4) width(3000) replace

// -----------------------------------------------------------------------------
**# Additional analysis 3: Gender-neutral training returns
// -----------------------------------------------------------------------------

* Model specification
local depvar       log_hourly_income_actual

local train_jr     cat_jr
local train_vol    cat_OJT_vol
local train_emp    cat_OJT_comp_emp
local train_oft    cat_OFT

// -----------------------------------------------------------------------------
**# 1. Overall job-related training model (gender-neutral)
// -----------------------------------------------------------------------------

local modelname_jr   returns_cat_jr_neutral

mi estimate, post: xtreg `depvar' ///
    i.`train_jr' ///
    `controls_time' ///
    `controls_career' ///
    `controls_job' ///
    `controls_family' ///
    , fe vce(cluster ID_t)

* Verify the analytical sample against the article and supplement.
assert e(N_mi)   == 40596
assert e(N_g_mi) == 6168
assert e(M_mi)   == 20

estimates store `modelname_jr'
estimates save "$OUTPUT/`modelname_jr'.ster", replace

// -----------------------------------------------------------------------------
**# 2. AMEs: overall job-related training
// -----------------------------------------------------------------------------

estimates restore `modelname_jr'
mimrgns, dydx(`train_jr') post cmdmargins
estimates store mar_cat_jr_neutral
estimates save "$OUTPUT/mar_cat_jr_neutral.ster", replace

// -----------------------------------------------------------------------------
**# 3. Joint subtype model (gender-neutral)
// -----------------------------------------------------------------------------

local modelname_sub   returns_subtypes_neutral

mi estimate, post: xtreg `depvar' ///
    i.`train_vol' ///
    i.`train_emp' ///
    i.`train_oft' ///
    `controls_time' ///
    `controls_career' ///
    `controls_job' ///
    `controls_family' ///
    , fe vce(cluster ID_t)

* Verify the analytical sample against the article and supplement.
assert e(N_mi)   == 40596
assert e(N_g_mi) == 6168
assert e(M_mi)   == 20

estimates store `modelname_sub'
estimates save "$OUTPUT/`modelname_sub'.ster", replace

// -----------------------------------------------------------------------------
**# 4. AMEs: subtypes
// -----------------------------------------------------------------------------

estimates restore `modelname_sub'
mimrgns, dydx(`train_vol') post cmdmargins
estimates store mar_cat_OJT_vol_neutral
estimates save "$OUTPUT/mar_cat_OJT_vol_neutral.ster", replace

estimates restore `modelname_sub'
mimrgns, dydx(`train_oft') post cmdmargins
estimates store mar_cat_OFT_neutral
estimates save "$OUTPUT/mar_cat_OFT_neutral.ster", replace

estimates restore `modelname_sub'
mimrgns, dydx(`train_emp') post cmdmargins
estimates store mar_cat_OJT_comp_emp_n
estimates save "$OUTPUT/mar_cat_OJT_comp_emp_n.ster", replace

// -----------------------------------------------------------------------------
**# Figure S7: Gender-neutral AMEs
// -----------------------------------------------------------------------------

coefplot    (mar_cat_jr_neutral,           msymbol(O) mcolor(gs5)  msize(small) ciopts(lcolor(gs5)  lwidth(vthin))) ///
            (mar_cat_OJT_vol_neutral,      msymbol(O) mcolor(gs7)  msize(small) ciopts(lcolor(gs7)  lwidth(vthin))) ///
            (mar_cat_OFT_neutral,          msymbol(O) mcolor(gs9)  msize(small) ciopts(lcolor(gs9)  lwidth(vthin))) ///
            (mar_cat_OJT_comp_emp_n, msymbol(O) mcolor(gs11) msize(small) ciopts(lcolor(gs11) lwidth(vthin))), ///
            transform(* = min(max((exp(@)-1),-0.08),0.08)) ///
            order(  1.cat_jr 2.cat_jr 3.cat_jr 4.cat_jr . ///
                    1.cat_OJT_vol 2.cat_OJT_vol 3.cat_OJT_vol 4.cat_OJT_vol . ///
                    1.cat_OFT 2.cat_OFT 3.cat_OFT . ///
                    1.cat_OJT_comp_emp 2.cat_OJT_comp_emp 3.cat_OJT_comp_emp 4.cat_OJT_comp_emp) ///
            groups( ?.cat_jr            = `""Job-related"        "training""' ///
                    ?.cat_OJT_vol       = `""Voluntary"          "OJT""' ///
                    ?.cat_OFT           = `"OFT"' ///
                    ?.cat_OJT_comp_emp  = `""Empl.-mandated"    "OJT""') ///
            xline(0, lcolor(black) lp(solid) lwidth(vthin)) ///
            graphregion(color(white)) plotregion(color(white)) bgcolor(white) graphregion(margin(small)) plotregion(margin(small)) ///
            xlabel(-0.08 "-0.08" -0.04 "-0.04" 0 "0" 0.04 "0.04" 0.08 "0.08", labsize(small) format(%4.2f)) ///
            xlabel(, labsize(vsmall) nogrid) ///
            ylabel(, labsize(vsmall) nogrid) ///
            xtitle("AME on gross hourly wages", size(small)) ///
            grid(none) nokey ///
            mlabel(cond(@pval<.05, string(@b,"%9.3f") + cond(@pval<.001,"***",cond(@pval<.01,"**","*")), "")) mlabs(vsmall) mlabp(1) mlabg(*.3) ///
            legend(off) ///
            name(Figure_S7, replace)

graph save Figure_S7 "$OUTPUT/Figure_S7.gph", replace
graph export "$OUTPUT/Figure_S7.eps", name(Figure_S7) replace
graph export "$OUTPUT/Figure_S7.png", name(Figure_S7) width(3000) replace

// -----------------------------------------------------------------------------
**# Robustness check 1: Alternative substantive accumulation categories
// -----------------------------------------------------------------------------

* Generate cumulative categories on each observation of each imputation.
* Cumulative training measures may differ across imputations even for a
* complete person-wave because earlier training spells were imputed.
* As in the original analysis, leave the derived alternative category
* unregistered in flong to preserve its imputation-specific values.
* Do not convert these data to wide or mlong.

capture program drop make_cat_cutpoints
program define make_cat_cutpoints

    syntax varname, GEN(name) CUTPOINTS(numlist ascending) LABEL(string)

    * Drop existing variable
    capture drop `gen'
    gen `gen' = .

    * Define zero category
    replace `gen' = 0 if `varlist' == 0

    * Assign positive categories based on fixed cut-points
    local ncuts : word count `cutpoints'
    local ncat = `ncuts' + 1

    local first : word 1 of `cutpoints'
    replace `gen' = 1 if `varlist' > 0 & `varlist' <= `first' & !mi(`varlist')

    forvalues i = 2/`ncuts' {
        local lower : word `=`i' - 1' of `cutpoints'
        local upper : word `i' of `cutpoints'

        replace `gen' = `i' if `varlist' > `lower' & ///
            `varlist' <= `upper' & !mi(`varlist')
    }

    local last : word `ncuts' of `cutpoints'
    replace `gen' = `ncat' if `varlist' > `last' & !mi(`varlist')

    * Build value labels
    local lblname `gen'_lbl
    capture label drop `lblname'
    label define `lblname' 0 "0"

    label define `lblname' 1 "1-`first'", add

    forvalues i = 2/`ncuts' {
        local lower : word `=`i' - 1' of `cutpoints'
        local upper : word `i' of `cutpoints'
        local lower_plus = `lower' + 1

        label define `lblname' `i' "`lower_plus'-`upper'", add
    }

    local last_plus = `last' + 1
    label define `lblname' `ncat' "`last_plus'+", add

    label values `gen' `lblname'
    label variable `gen' "`label'"

end

// -----------------------------------------------------------------------------
**# Define alternative cumulative training categories (hours)
// -----------------------------------------------------------------------------

* Job-related training:
* 0 hours, up to one working day, up to two working days,
* approximately one working week, up to two working weeks, more than two weeks

make_cat_cutpoints sum_jr, ///
    gen(cat_jr_alt) ///
    cutpoints(8 16 40 80) ///
    label("Alternative categorisation of cumulative job-related training duration")

capture program drop make_cat_cutpoints

// -----------------------------------------------------------------------------
**# Fixed-effects model with alternative accumulation categories
// -----------------------------------------------------------------------------

* Model specification
local depvar       log_hourly_income_actual
local modelname    returns_cat_jr_alt
local marginsname  mar_cat_jr_alt

local trainvar     cat_jr_alt

// -----------------------------------------------------------------------------
**# Estimate individual fixed-effects regression model
// -----------------------------------------------------------------------------

mi estimate, post: xtreg `depvar' ///
    i.`trainvar'##i.female ///
    `controls_time' ///
    `controls_career' ///
    `controls_job' ///
    `controls_family' ///
    , fe vce(cluster ID_t)

* Verify the analytical sample against the article and supplement.
assert e(N_mi)   == 40596
assert e(N_g_mi) == 6168
assert e(M_mi)   == 20

estimates store `modelname'
estimates save "$OUTPUT/`modelname'.ster", replace

// -----------------------------------------------------------------------------
**# Export full regression model (auxiliary table)
// -----------------------------------------------------------------------------

estimates restore `modelname'

esttab `modelname' using "$OUTPUT/`modelname'_supplement.rtf", ///
    replace ///
    label ///
    se ///
    b(3) se(3) ///
    star(* 0.05 ** 0.01 *** 0.001) ///
    nobaselevels ///
    noomitted ///
    noobs ///
    compress ///
    nogaps ///
    coeflabels( ///
        1.`trainvar' "1-8" ///
        2.`trainvar' "9-16" ///
        3.`trainvar' "17-40" ///
        4.`trainvar' "41-80" ///
        5.`trainvar' "81+" ///
        1.`trainvar'#1.female "1-8 # Female" ///
        2.`trainvar'#1.female "9-16 # Female" ///
        3.`trainvar'#1.female "17-40 # Female" ///
        4.`trainvar'#1.female "41-80 # Female" ///
        5.`trainvar'#1.female "81+ # Female" ///
        1.female "Female" ///
        age "Age" ///
        c.age#c.age "Age squared" ///
        ltenure "Job tenure" ///
        c.ltenure#c.ltenure "Job tenure squared" ///
        lemp_exp "Employment experience" ///
        c.lemp_exp#c.lemp_exp "Employment experience squared" ///
        lmonthly_hours_actual "Monthly working hours" ///
        1.lfixed_term "Fixed-term contract" ///
        1.lpublic_sector "Public sector" ///
        1.loccseg "Other production occupations" ///
        2.loccseg "Health occupations" ///
        3.loccseg "Social and cultural service occupations" ///
        4.loccseg "Management and organisational occupations" ///
        5.loccseg "Business services occupations" ///
        6.loccseg "IT and science-related service occupations" ///
        7.loccseg "Sales and other service occupations" ///
        8.loccseg "Traffic and logistics occupations" ///
        1.lovertime "Overtime: compensated with paid leave" ///
        2.lovertime "Overtime: partly or fully paid" ///
        3.lovertime "Overtime: not compensated" ///
        lyrsedu "Years of education" ///
        2.lhhsize "Household size: 2 persons" ///
        3.lhhsize "Household size: 3 persons" ///
        4.lhhsize "Household size: 4 persons" ///
        5.lhhsize "Household size: 5 or more persons" ///
        1.lchildhh14_number "Children under 14: 1" ///
        2.lchildhh14_number "Children under 14: 2" ///
        3.lchildhh14_number "Children under 14: 3 or more" ///
        1.lchildhh14_number#1.female "1 child under 14 # Female" ///
        2.lchildhh14_number#1.female "2 children under 14 # Female" ///
        3.lchildhh14_number#1.female "3+ children under 14 # Female" ///
        _cons "Constant" ///
    ) ///
    stats( ///
        N_mi N_g_mi M_mi F_mi df_m_mi df_r_mi p_mi g_avg_mi, ///
        labels( ///
            "Observations" ///
            "Individuals" ///
            "Imputations" ///
            "F statistic" ///
            "Model df" ///
            "Residual df" ///
            "Prob. > F" ///
            "Avg. waves" ///
        ) ///
        fmt(0 0 0 3 0 3 3 3) ///
    ) ///
    mtitles("Log gross hourly wage") ///
    nonotes ///
    addnotes("Source: National Educational Panel Study (NEPS, SC6, 16-0-0). Coefficients; robust standard errors clustered at the individual level in parentheses. *** p < 0.001, ** p < 0.01, * p < 0.05.")

// -----------------------------------------------------------------------------
**# Joint AMEs by gender (input for contrasts)
// -----------------------------------------------------------------------------

estimates restore `modelname'

mimrgns female, dydx(`trainvar') post cmdmargins

estimates store `marginsname'
estimates save "$OUTPUT/`marginsname'.ster", replace

* Export joint AMEs (auxiliary table)
estimates restore `marginsname'

outreg2 using "$OUTPUT/`marginsname'", ///
    word replace label ///
    drop(0bno.female 1o.female) ///
    stats(coef se pval) ///
    alpha(0.001, 0.01, 0.05) ///
    symbol(***, **, *) ///
    dec(3)

// -----------------------------------------------------------------------------
**# Estimate AMEs separately for men and women
// -----------------------------------------------------------------------------

foreach num of numlist 0 1 {

    estimates restore `modelname'

    mimrgns if female == `num', dydx(`trainvar') post cmdmargins

    estimates store mar_`trainvar'_`num'
    estimates save "$OUTPUT/mar_`trainvar'_`num'.ster", replace
}

* Export gender-specific AMEs (auxiliary table)
foreach num of numlist 0 1 {

    local gender = cond(`num' == 0, "Male", "Female")
    local replaceopt = cond(`num' == 0, "replace", "")

    estimates restore mar_`trainvar'_`num'

    outreg2 using "$OUTPUT/mar_`trainvar'_gender", ///
        word `replaceopt' label ///
        ctitle("`gender'") ///
        stats(coef se pval) ///
        alpha(0.001, 0.01, 0.05) ///
        symbol(***, **, *) ///
        dec(3)
}

// -----------------------------------------------------------------------------
**# Within-category gender differences (female minus male)
// -----------------------------------------------------------------------------

levelsof `trainvar', local(levels)

foreach k of local levels {
    if `k' != 0 {

        estimates restore `marginsname'

        nlcom d_`k'_`trainvar': ///
            _b[`k'.`trainvar':1.female] - ///
            _b[`k'.`trainvar':0bn.female], post

        estimates store d_`trainvar'_Q`k'
        estimates save "$OUTPUT/d_`trainvar'_Q`k'.ster", replace
    }
}

* Export Table S9: gender differences by alternative accumulation category
levelsof `trainvar', local(levels)

local first = 1

foreach k of local levels {
    if `k' != 0 {

        estimates restore d_`trainvar'_Q`k'

        local replaceopt = cond(`first' == 1, "replace", "")
        local category_label : label (`trainvar') `k'

        outreg2 using "$OUTPUT/Table_S9", ///
            word `replaceopt' label depvar ///
            ctitle("`category_label'") ///
            stats(coef se pval) ///
            alpha(0.001, 0.01, 0.05) ///
            symbol(***, **, *) ///
            dec(3)

        local first = 0
    }
}

// -----------------------------------------------------------------------------
**# Robustness check 2: Models without employment-related controls
// -----------------------------------------------------------------------------

* Model specification
local depvar       log_hourly_income_actual
local modelname    returns_cat_jr_rc1
local marginsname  mar_cat_jr_rc1

local trainvar     cat_jr

// -----------------------------------------------------------------------------
**# Estimate individual fixed-effects regression model
// -----------------------------------------------------------------------------

mi estimate, post: xtreg `depvar' ///
    i.`trainvar'##i.female ///
    `controls_time' ///
    `controls_career_nojob' ///
    `controls_family' ///
    , fe vce(cluster ID_t)

* Verify the analytical sample against the article and supplement.
assert e(N_mi)   == 40596
assert e(N_g_mi) == 6168
assert e(M_mi)   == 20

estimates store `modelname'
estimates save "$OUTPUT/`modelname'.ster", replace

// -----------------------------------------------------------------------------
**# Export full regression model (auxiliary table)
// -----------------------------------------------------------------------------

estimates restore `modelname'

esttab `modelname' using "$OUTPUT/`modelname'_supplement.rtf", ///
    replace ///
    label ///
    se ///
    b(3) se(3) ///
    star(* 0.05 ** 0.01 *** 0.001) ///
    nobaselevels ///
    noomitted ///
    noobs ///
    compress ///
    nogaps ///
    coeflabels( ///
        1.`trainvar' "Q1" ///
        2.`trainvar' "Q2" ///
        3.`trainvar' "Q3" ///
        4.`trainvar' "Q4" ///
        1.`trainvar'#1.female "Q1 # Female" ///
        2.`trainvar'#1.female "Q2 # Female" ///
        3.`trainvar'#1.female "Q3 # Female" ///
        4.`trainvar'#1.female "Q4 # Female" ///
        1.female "Female" ///
        age "Age" ///
        c.age#c.age "Age squared" ///
        lemp_exp "Employment experience" ///
        c.lemp_exp#c.lemp_exp "Employment experience squared" ///
        lyrsedu "Years of education" ///
        2.lhhsize "Household size: 2 persons" ///
        3.lhhsize "Household size: 3 persons" ///
        4.lhhsize "Household size: 4 persons" ///
        5.lhhsize "Household size: 5 or more persons" ///
        1.lchildhh14_number "Children under 14: 1" ///
        2.lchildhh14_number "Children under 14: 2" ///
        3.lchildhh14_number "Children under 14: 3 or more" ///
        1.lchildhh14_number#1.female "1 child under 14 # Female" ///
        2.lchildhh14_number#1.female "2 children under 14 # Female" ///
        3.lchildhh14_number#1.female "3+ children under 14 # Female" ///
        _cons "Constant" ///
    ) ///
    stats( ///
        N_mi N_g_mi M_mi F_mi df_m_mi df_r_mi p_mi g_avg_mi, ///
        labels( ///
            "Observations" ///
            "Individuals" ///
            "Imputations" ///
            "F statistic" ///
            "Model df" ///
            "Residual df" ///
            "Prob. > F" ///
            "Avg. waves" ///
        ) ///
        fmt(0 0 0 3 0 3 3 3) ///
    ) ///
    mtitles("Log gross hourly wage") ///
    nonotes ///
    addnotes("Source: National Educational Panel Study (NEPS, SC6, 16-0-0). Coefficients; robust standard errors clustered at the individual level in parentheses. *** p < 0.001, ** p < 0.01, * p < 0.05.")

// -----------------------------------------------------------------------------
**# Joint AMEs by gender (input for contrasts)
// -----------------------------------------------------------------------------

estimates restore `modelname'

mimrgns female, dydx(`trainvar') post cmdmargins

estimates store `marginsname'
estimates save "$OUTPUT/`marginsname'.ster", replace

* Export joint AMEs (auxiliary table)
estimates restore `marginsname'

outreg2 using "$OUTPUT/`marginsname'", ///
    word replace label ///
    drop(0bno.female 1o.female) ///
    stats(coef se pval) ///
    alpha(0.001, 0.01, 0.05) ///
    symbol(***, **, *) ///
    dec(3)

// -----------------------------------------------------------------------------
**# Estimate AMEs separately for men and women
// -----------------------------------------------------------------------------

foreach num of numlist 0 1 {

    estimates restore `modelname'

    mimrgns if female == `num', dydx(`trainvar') post cmdmargins

    estimates store mar_`trainvar'_rc1_`num'
    estimates save "$OUTPUT/mar_`trainvar'_rc1_`num'.ster", replace
}

* Export gender-specific AMEs (auxiliary table)
foreach num of numlist 0 1 {

    local gender = cond(`num' == 0, "Male", "Female")
    local replaceopt = cond(`num' == 0, "replace", "")

    estimates restore mar_`trainvar'_rc1_`num'

    outreg2 using "$OUTPUT/mar_`trainvar'_rc1_gender", ///
        word `replaceopt' label ///
        ctitle("`gender'") ///
        stats(coef se pval) ///
        alpha(0.001, 0.01, 0.05) ///
        symbol(***, **, *) ///
        dec(3)
}

// -----------------------------------------------------------------------------
**# Within-category gender differences (female minus male)
// -----------------------------------------------------------------------------

levelsof `trainvar', local(levels)

foreach k of local levels {
    if `k' != 0 {

        estimates restore `marginsname'

        nlcom d_`k'_`trainvar': ///
            _b[`k'.`trainvar':1.female] - ///
            _b[`k'.`trainvar':0bn.female], post

        estimates store d_`trainvar'_rc1_Q`k'
        estimates save "$OUTPUT/d_`trainvar'_rc1_Q`k'.ster", replace
    }
}

* Export gender differences by accumulation category (Figure S9)
levelsof `trainvar', local(levels)

local first = 1

foreach k of local levels {
    if `k' != 0 {

        estimates restore d_`trainvar'_rc1_Q`k'

        local replaceopt = cond(`first' == 1, "replace", "")

        outreg2 using "$OUTPUT/`trainvar'_rc1_gender_differences", ///
            word `replaceopt' label depvar ///
            ctitle("Q`k'") ///
            stats(coef se pval) ///
            alpha(0.001, 0.01, 0.05) ///
            symbol(***, **, *) ///
            dec(3)

        local first = 0
    }
}

// -----------------------------------------------------------------------------
**# Training subtype model without employment-related controls
// -----------------------------------------------------------------------------

* Model specification
local depvar       log_hourly_income_actual
local modelname    returns_subtypes_rc1
local marginsname  mar_subtypes_rc1

local train_vol    cat_OJT_vol
local train_emp    cat_OJT_comp_emp
local train_oft    cat_OFT

// -----------------------------------------------------------------------------
**# Estimate individual fixed-effects regression model
// -----------------------------------------------------------------------------

mi estimate, post: xtreg `depvar' ///
    i.`train_vol'##i.female ///
    i.`train_emp'##i.female ///
    i.`train_oft'##i.female ///
    `controls_time' ///
    `controls_career_nojob' ///
    `controls_family' ///
    , fe vce(cluster ID_t)

* Verify the analytical sample against the article and supplement.
assert e(N_mi)   == 40596
assert e(N_g_mi) == 6168
assert e(M_mi)   == 20

estimates store `modelname'
estimates save "$OUTPUT/`modelname'.ster", replace

// -----------------------------------------------------------------------------
**# Export full regression model (auxiliary table)
// -----------------------------------------------------------------------------

estimates restore `modelname'

esttab `modelname' using "$OUTPUT/`modelname'_supplement.rtf", ///
    replace ///
    label ///
    se ///
    b(3) se(3) ///
    star(* 0.05 ** 0.01 *** 0.001) ///
    nobaselevels ///
    noomitted ///
    noobs ///
    compress ///
    nogaps ///
    coeflabels( ///
        1.`train_vol' "Voluntary OJT: Q1" ///
        2.`train_vol' "Voluntary OJT: Q2" ///
        3.`train_vol' "Voluntary OJT: Q3" ///
        4.`train_vol' "Voluntary OJT: Q4" ///
        1.`train_vol'#1.female "Voluntary OJT: Q1 # Female" ///
        2.`train_vol'#1.female "Voluntary OJT: Q2 # Female" ///
        3.`train_vol'#1.female "Voluntary OJT: Q3 # Female" ///
        4.`train_vol'#1.female "Voluntary OJT: Q4 # Female" ///
        1.`train_emp' "Employer-mandated OJT: Q1" ///
        2.`train_emp' "Employer-mandated OJT: Q2" ///
        3.`train_emp' "Employer-mandated OJT: Q3" ///
        4.`train_emp' "Employer-mandated OJT: Q4" ///
        1.`train_emp'#1.female "Employer-mandated OJT: Q1 # Female" ///
        2.`train_emp'#1.female "Employer-mandated OJT: Q2 # Female" ///
        3.`train_emp'#1.female "Employer-mandated OJT: Q3 # Female" ///
        4.`train_emp'#1.female "Employer-mandated OJT: Q4 # Female" ///
        1.`train_oft' "OFT: Q1" ///
        2.`train_oft' "OFT: Q2" ///
        3.`train_oft' "OFT: Q3" ///
        1.`train_oft'#1.female "OFT: Q1 # Female" ///
        2.`train_oft'#1.female "OFT: Q2 # Female" ///
        3.`train_oft'#1.female "OFT: Q3 # Female" ///
        1.female "Female" ///
        age "Age" ///
        c.age#c.age "Age squared" ///
        lemp_exp "Employment experience" ///
        c.lemp_exp#c.lemp_exp "Employment experience squared" ///
        lyrsedu "Years of education" ///
        2.lhhsize "Household size: 2 persons" ///
        3.lhhsize "Household size: 3 persons" ///
        4.lhhsize "Household size: 4 persons" ///
        5.lhhsize "Household size: 5 or more persons" ///
        1.lchildhh14_number "Children under 14: 1" ///
        2.lchildhh14_number "Children under 14: 2" ///
        3.lchildhh14_number "Children under 14: 3 or more" ///
        1.lchildhh14_number#1.female "1 child under 14 # Female" ///
        2.lchildhh14_number#1.female "2 children under 14 # Female" ///
        3.lchildhh14_number#1.female "3+ children under 14 # Female" ///
        _cons "Constant" ///
    ) ///
    stats( ///
        N_mi N_g_mi M_mi F_mi df_m_mi df_r_mi p_mi g_avg_mi, ///
        labels( ///
            "Observations" ///
            "Individuals" ///
            "Imputations" ///
            "F statistic" ///
            "Model df" ///
            "Residual df" ///
            "Prob. > F" ///
            "Avg. waves" ///
        ) ///
        fmt(0 0 0 3 0 3 3 3) ///
    ) ///
    mtitles("Log gross hourly wage") ///
    nonotes ///
    addnotes("Source: National Educational Panel Study (NEPS, SC6, 16-0-0). Coefficients; robust standard errors clustered at the individual level in parentheses. *** p < 0.001, ** p < 0.01, * p < 0.05.")

// -----------------------------------------------------------------------------
**# Joint AMEs by gender and training subtype (input for contrasts)
// -----------------------------------------------------------------------------

estimates restore `modelname'

mimrgns female, dydx(`train_vol' `train_emp' `train_oft') ///
    post cmdmargins

estimates store `marginsname'
estimates save "$OUTPUT/`marginsname'.ster", replace

* Export: AME subtypes
estimates restore `marginsname'

outreg2 using "$OUTPUT/`marginsname'", ///
    word replace label ///
    drop(0bno.female 1o.female) ///
    stats(coef se pval) ///
    alpha(0.001, 0.01, 0.05) ///
    symbol(***, **, *) ///
    dec(3)

// -----------------------------------------------------------------------------
**# Estimate AMEs by gender and training type
// -----------------------------------------------------------------------------

foreach trainvar in `train_vol' `train_emp' `train_oft' {
    foreach num of numlist 0 1 {

        estimates restore `modelname'
        mimrgns if female ==`num', dydx(`trainvar') post cmdmargins
        estimates store mar_`trainvar'_rc1_`num'
        estimates save "$OUTPUT/mar_`trainvar'_rc1_`num'.ster", replace
    }
}

* Export
foreach trainvar in `train_vol' `train_emp' `train_oft' {
    foreach num of numlist 0 1 {

        local gender = cond(`num' == 0, "Male", "Female")
        local replaceopt = cond(`num' == 0, "replace", "")

        estimates restore mar_`trainvar'_rc1_`num'

        outreg2 using "$OUTPUT/mar_`trainvar'_rc1_gender", ///
            word `replaceopt' label ///
            ctitle("`gender'") ///
            stats(coef se pval) ///
            alpha(0.001, 0.01, 0.05) ///
            symbol(***, **, *) ///
            dec(3)
    }
}

// -----------------------------------------------------------------------------
**# Within-category gender differences (female minus male)
// -----------------------------------------------------------------------------

foreach trainvar in `train_vol' `train_emp' `train_oft' {

    levelsof `trainvar', local(levels)

    foreach k of local levels {
        if `k' != 0 {

            estimates restore `marginsname'

            nlcom d_`k'_`trainvar': ///
                _b[`k'.`trainvar':1.female] - ///
                _b[`k'.`trainvar':0bn.female], post

            estimates store d_`trainvar'_rc1_Q`k'
            estimates save "$OUTPUT/d_`trainvar'_rc1_Q`k'.ster", replace
        }
    }
}

* Export
local train_all cat_OJT_vol cat_OJT_comp_emp cat_OFT

foreach trainvar of local train_all {

    levelsof `trainvar', local(levels)

    local first = 1

    foreach k of local levels {
        if `k' != 0 {

            estimates restore d_`trainvar'_rc1_Q`k'

            local replaceopt = cond(`first' == 1, "replace", "")

            outreg2 using "$OUTPUT/`trainvar'_rc1_gender_differences", ///
                word `replaceopt' label depvar ///
                ctitle("Q`k'") ///
                stats(coef se pval) ///
                alpha(0.001, 0.01, 0.05) ///
                symbol(***, **, *) ///
                dec(3)

            local first = 0
        }
    }
}

**# Figure S8: Gender-specific AMEs without employment-related controls
coefplot    (mar_cat_jr_rc1_0,           msymbol(O) mcolor(gs5)     msize(small) ciopts(lcolor(gs5)     lwidth(vthin))) ///
            (mar_cat_OJT_vol_rc1_0,      msymbol(O) mcolor(gs7)     msize(small) ciopts(lcolor(gs7)     lwidth(vthin))) ///
            (mar_cat_OFT_rc1_0,          msymbol(O) mcolor(gs9)     msize(small) ciopts(lcolor(gs9)     lwidth(vthin))) ///
            (mar_cat_OJT_comp_emp_rc1_0, msymbol(O) mcolor(gs11)    msize(small) ciopts(lcolor(gs11)    lwidth(vthin))), bylabel(Male)  ///
    ||      (mar_cat_jr_rc1_1,           msymbol(O) mcolor(gs5)     msize(small) ciopts(lcolor(gs5)     lwidth(vthin))) ///
            (mar_cat_OJT_vol_rc1_1,      msymbol(O) mcolor(gs7)     msize(small) ciopts(lcolor(gs7)     lwidth(vthin))) ///
            (mar_cat_OFT_rc1_1,          msymbol(O) mcolor(gs9)     msize(small) ciopts(lcolor(gs9)     lwidth(vthin))) ///
            (mar_cat_OJT_comp_emp_rc1_1, msymbol(O) mcolor(gs11)    msize(small) ciopts(lcolor(gs11)    lwidth(vthin))), bylabel(Female)  ///
    ||      , transform(* = min(max((exp(@)-1),-0.08),0.08)) ///
            order(  1.cat_jr 2.cat_jr 3.cat_jr 4.cat_jr . ///
                    1.cat_OJT_vol 2.cat_OJT_vol 3.cat_OJT_vol 4.cat_OJT_vol . ///
                    1.cat_OFT 2.cat_OFT 3.cat_OFT . ///
                    1.cat_OJT_comp_emp 2.cat_OJT_comp_emp 3.cat_OJT_comp_emp 4.cat_OJT_comp_emp) ///
            groups( ?.cat_jr            = `""Job-related"           "training""' ///
                    ?.cat_OJT_vol       = `""Voluntary"             "OJT""'     ///
                    ?.cat_OFT           = `"OFT"'                               ///
                    ?.cat_OJT_comp_emp  = `""Empl.-mandated"    "OJT""')    ///
            xline(0, lcolor(black) lp(solid) lwidth(vthin)) ///
            graphregion(color(white)) plotregion(color(white)) bgcolor(white) graphregion(margin(small)) plotregion(margin(small)) ///
            xlabel(-0.08 "-0.08" -0.04 "-0.04" 0 "0" 0.04 "0.04" 0.08 "0.08", labsize(small) format(%4.2f)) ///
            xlabel(, labsize(vsmall) nogrid) ///
            ylabel(, labsize(vsmall) nogrid) ///
            xtitle("AME on gross hourly wages", size(small)) ///
            grid(none) nokey ///
            mlabel(cond(@pval<.05, string(@b,"%9.3f") + cond(@pval<.001,"***",cond(@pval<.01,"**","*")), "")) mlabs(vsmall) mlabp(1) mlabg(*.3) ///
            legend(off) ///
            name(Figure_S8, replace)

graph save Figure_S8 "$OUTPUT/Figure_S8.gph", replace
graph export "$OUTPUT/Figure_S8.eps", name(Figure_S8) replace
graph export "$OUTPUT/Figure_S8.png", name(Figure_S8) width(3000) replace

// -----------------------------------------------------------------------------
**# Figure S9: Gender differences in AMEs without employment-related controls
// -----------------------------------------------------------------------------

coefplot    (d_cat_jr_rc1_Q1,           msymbol(O) mcolor(gs5)      msize(small) ciopts(lcolor(gs5)     lwidth(vthin))) ///
            (d_cat_jr_rc1_Q2,           msymbol(O) mcolor(gs5)      msize(small) ciopts(lcolor(gs5)     lwidth(vthin))) ///
            (d_cat_jr_rc1_Q3,           msymbol(O) mcolor(gs5)      msize(small) ciopts(lcolor(gs5)     lwidth(vthin))) ///
            (d_cat_jr_rc1_Q4,           msymbol(O) mcolor(gs5)      msize(small) ciopts(lcolor(gs5)     lwidth(vthin))) ///
            (d_cat_OJT_vol_rc1_Q1,      msymbol(O) mcolor(gs7)      msize(small) ciopts(lcolor(gs7)     lwidth(vthin))) ///
            (d_cat_OJT_vol_rc1_Q2,      msymbol(O) mcolor(gs7)      msize(small) ciopts(lcolor(gs7)     lwidth(vthin))) ///
            (d_cat_OJT_vol_rc1_Q3,      msymbol(O) mcolor(gs7)      msize(small) ciopts(lcolor(gs7)     lwidth(vthin))) ///
            (d_cat_OJT_vol_rc1_Q4,      msymbol(O) mcolor(gs7)      msize(small) ciopts(lcolor(gs7)     lwidth(vthin))) ///
            (d_cat_OFT_rc1_Q1,          msymbol(O) mcolor(gs9)      msize(small) ciopts(lcolor(gs9)     lwidth(vthin))) ///
            (d_cat_OFT_rc1_Q2,          msymbol(O) mcolor(gs9)      msize(small) ciopts(lcolor(gs9)     lwidth(vthin))) ///
            (d_cat_OFT_rc1_Q3,          msymbol(O) mcolor(gs9)      msize(small) ciopts(lcolor(gs9)     lwidth(vthin))) ///
            (d_cat_OJT_comp_emp_rc1_Q1, msymbol(O) mcolor(gs11) msize(small) ciopts(lcolor(gs11)    lwidth(vthin))) ///
            (d_cat_OJT_comp_emp_rc1_Q2, msymbol(O) mcolor(gs11) msize(small) ciopts(lcolor(gs11)    lwidth(vthin))) ///
            (d_cat_OJT_comp_emp_rc1_Q3, msymbol(O) mcolor(gs11) msize(small) ciopts(lcolor(gs11)    lwidth(vthin))) ///
            (d_cat_OJT_comp_emp_rc1_Q4, msymbol(O) mcolor(gs11) msize(small) ciopts(lcolor(gs11)    lwidth(vthin))) ///
            , transform(* = min(max((exp(@)-1),-0.15),0.15)) ///
            coeflabels( d_1_cat_jr="Q1: 1–17" ///
                        d_2_cat_jr="Q2: 18–40" ///
                        d_3_cat_jr="Q3: 41–90" ///
                        d_4_cat_jr="Q4: 91+" ///
                        d_1_cat_OJT_vol="Q1: 1–15" ///
                        d_2_cat_OJT_vol="Q2: 16–31" ///
                        d_3_cat_OJT_vol="Q3: 32–70" ///
                        d_4_cat_OJT_vol="Q4: 71+" ///
                        d_1_cat_OFT="Q1: 1–8" ///
                        d_2_cat_OFT="Q2: 9–20" ///
                        d_3_cat_OFT="Q3: 21+" ///
                        d_1_cat_OJT_comp_emp="Q1: 1–9" ///
                        d_2_cat_OJT_comp_emp="Q2: 10–23" ///
                        d_3_cat_OJT_comp_emp="Q3: 24–46" ///
                        d_4_cat_OJT_comp_emp="Q4: 47+") ///
            order(  d_1_cat_jr d_2_cat_jr d_3_cat_jr d_4_cat_jr . ///
                    d_1_cat_OJT_vol d_2_cat_OJT_vol d_3_cat_OJT_vol d_4_cat_OJT_vol . ///
                    d_1_cat_OFT d_2_cat_OFT d_3_cat_OFT . ///
                    d_1_cat_OJT_comp_emp d_2_cat_OJT_comp_emp d_3_cat_OJT_comp_emp d_4_cat_OJT_comp_emp) ///
            groups( d_?_cat_jr          = `""Job-related"       "training""' ///
                    d_?_cat_OJT_vol         = `""Voluntary"         "OJT""' ///
                    d_?_cat_OFT             = `"OFT"' ///
                    d_?_cat_OJT_comp_emp    = `""Empl.-mandated"    "OJT""') ///
            xline(0, lcolor(black) lp(solid) lwidth(vthin)) ///
            graphregion(color(white)) ///
            plotregion(color(white)) ///
            bgcolor(white) ///
            graphregion(margin(small)) ///
            plotregion(margin(small)) ///
            xlabel(-0.15 "-0.15" -0.1 "-0.1" -0.05 "-0.05" 0 "0" 0.05 "0.05" 0.1 "0.1" 0.15 "0.15", labsize(small) format(%4.2f)) ///
            xlabel(, labsize(vsmall) nogrid) ///
            ylabel(, labsize(vsmall) nogrid) ///
            xtitle("Gender differences in AMEs on gross hourly wages", size(small)) ///
            grid(none) ///
            mlabel(string(@b,"%9.3f") + cond(@pval<.001,"***",cond(@pval<.01,"**",cond(@pval<.05,"*","")))) ///
            mlabs(vsmall) ///
            mlabp(11) ///
            mlabg(*.3) ///
            legend(off) ///
            name(Figure_S9, replace)

graph save Figure_S9 "$OUTPUT/Figure_S9.gph", replace
graph export "$OUTPUT/Figure_S9.eps", name(Figure_S9) replace
graph export "$OUTPUT/Figure_S9.png", name(Figure_S9) width(3000) replace
