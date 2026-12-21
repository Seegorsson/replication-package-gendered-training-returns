/*------------------------------------------------------------------------------
Title:   Gendered Returns to Further Training: Can Non-Formal Training Help
         Close the Gender Pay Gap?
Journal: European Sociological Review
Authors: Marco Seegers and Martin Ehlert

Replication package: Multivariate analyses (main models)
Outputs: Figures 1 and 2 (main manuscript)
         Tables S2-S4 and S7-S8 (Online Supplement)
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

* Load the final multiply imputed analysis dataset.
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

* Controls: job and employment characteristics
local controls_job ///
    c.lmonthly_hours_actual ///
    i.lfixed_term ///
    i.lpublic_sector ///
    i.loccseg ///
    i.lovertime

* Controls: demographics, household, and family context
* Verify the variable abbreviation in the original do-file against the
* explicit variable name used in the published regression tables.
local controls_family ///
    c.lyrsedu ///
    i.lhhsize ///
    i.lchildhh14_number##i.female

// -----------------------------------------------------------------------------
**# Model 1: Job-related further training
// -----------------------------------------------------------------------------

* Model specification
local depvar       log_hourly_income_actual
local modelname    returns_cat_jr
local marginsname  mar_cat_jr

local trainvar     cat_jr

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

* Verify that the estimated sample matches the published analysis.
assert e(N_mi)   == 40596
assert e(N_g_mi) == 6168
assert e(M_mi)   == 20

estimates store `modelname'
estimates save "$OUTPUT/`modelname'.ster", replace

// -----------------------------------------------------------------------------
**# Table S7: Full regression model (job-related further training)
// -----------------------------------------------------------------------------

estimates restore `modelname'

esttab `modelname' using "$OUTPUT/Table_S7.rtf", ///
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

* Export joint AMEs for documentation (not the gender-specific Table S2 fragments)
estimates restore `marginsname'

outreg2 using "$OUTPUT/AME_cat_jr_joint", ///
    word replace label ///
    drop(0bno.female 1o.female) ///
    stats(coef se pval) ///
    alpha(0.001, 0.01, 0.05) ///
    symbol(***, **, *) ///
    dec(3)

// -----------------------------------------------------------------------------
**# Table S2: Gender-specific AMEs, job-related further training
// -----------------------------------------------------------------------------

foreach num of numlist 0 1 {

    estimates restore `modelname'

    mimrgns if female == `num', dydx(`trainvar') post cmdmargins

    estimates store mar_`trainvar'_`num'
    estimates save "$OUTPUT/mar_`trainvar'_`num'.ster", replace
}

* Export gender-specific AMEs (Table S2)
foreach num of numlist 0 1 {

    local gender = cond(`num' == 0, "Male", "Female")
    local replaceopt = cond(`num' == 0, "replace", "")

    estimates restore mar_`trainvar'_`num'

    outreg2 using "$OUTPUT/Table_S2_`trainvar'", ///
        word `replaceopt' label ///
        ctitle("`gender'") ///
        stats(coef se pval) ///
        alpha(0.001, 0.01, 0.05) ///
        symbol(***, **, *) ///
        dec(3)
}

// -----------------------------------------------------------------------------
**# Table S3: Within-category gender differences (female minus male)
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

* Export gender differences by accumulation category (Table S3)
levelsof `trainvar', local(levels)

local first = 1

foreach k of local levels {
    if `k' != 0 {

        estimates restore d_`trainvar'_Q`k'

        local replaceopt = cond(`first' == 1, "replace", "")

        outreg2 using "$OUTPUT/Table_S3_`trainvar'", ///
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
**# Table S4: Pairwise differences in gender gaps (Q1 minus higher category)
// -----------------------------------------------------------------------------

levelsof `trainvar', local(levels)

foreach k of local levels {
    if `k' > 1 {

        estimates restore `marginsname'

        nlcom d_1_`k'_`trainvar': ///
            ( ///
                _b[1.`trainvar':1.female] - ///
                _b[1.`trainvar':0bn.female] ///
            ) ///
            - ///
            ( ///
                _b[`k'.`trainvar':1.female] - ///
                _b[`k'.`trainvar':0bn.female] ///
            ), post

        estimates store d_`trainvar'_Q1_Q`k'
        estimates save "$OUTPUT/d_`trainvar'_Q1_Q`k'.ster", replace
    }
}

* Export pairwise comparisons of gender differences (Table S4)
levelsof `trainvar', local(levels)

local first = 1

foreach k of local levels {
    if `k' > 1 {

        estimates restore d_`trainvar'_Q1_Q`k'

        local replaceopt = cond(`first' == 1, "replace", "")

        outreg2 using "$OUTPUT/Table_S4_`trainvar'", ///
            word `replaceopt' label depvar ///
            ctitle("Q1 vs. Q`k'") ///
            stats(coef se pval) ///
            alpha(0.001, 0.01, 0.05) ///
            symbol(***, **, *) ///
            dec(3)

        local first = 0
    }
}

// -----------------------------------------------------------------------------
**# Model 2: Training subtypes (joint model)
// -----------------------------------------------------------------------------

* Model specification
local depvar       log_hourly_income_actual
local modelname    returns_subtypes
local marginsname  mar_subtypes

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
    `controls_career' ///
    `controls_job' ///
    `controls_family' ///
    , fe vce(cluster ID_t)

* Verify that the estimated sample matches the published analysis.
assert e(N_mi)   == 40596
assert e(N_g_mi) == 6168
assert e(M_mi)   == 20

estimates store `modelname'
estimates save "$OUTPUT/`modelname'.ster", replace

// -----------------------------------------------------------------------------
**# Table S8: Full regression model (training subtypes)
// -----------------------------------------------------------------------------

estimates restore `modelname'

esttab `modelname' using "$OUTPUT/Table_S8.rtf", ///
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
**# Joint AMEs by gender and training subtype (input for contrasts)
// -----------------------------------------------------------------------------

estimates restore `modelname'

mimrgns female, dydx(`train_vol' `train_emp' `train_oft') ///
    post cmdmargins

estimates store `marginsname'
estimates save "$OUTPUT/`marginsname'.ster", replace

* Export joint AMEs for documentation (not the gender-specific Table S2 fragments)
estimates restore `marginsname'

outreg2 using "$OUTPUT/AME_subtypes_joint", ///
    word replace label ///
    drop(0bno.female 1o.female) ///
    stats(coef se pval) ///
    alpha(0.001, 0.01, 0.05) ///
    symbol(***, **, *) ///
    dec(3)

// -----------------------------------------------------------------------------
**# Table S2: Gender-specific AMEs, training subtypes
// -----------------------------------------------------------------------------

foreach trainvar in `train_vol' `train_emp' `train_oft' {
    foreach num of numlist 0 1 {

        estimates restore `modelname'
        mimrgns if female == `num', dydx(`trainvar') post cmdmargins
        estimates store mar_`trainvar'_`num'
        estimates save "$OUTPUT/mar_`trainvar'_`num'.ster", replace
    }
}

* Export gender-specific AMEs (Table S2)
foreach trainvar in `train_vol' `train_emp' `train_oft' {
    foreach num of numlist 0 1 {

        local gender = cond(`num' == 0, "Male", "Female")
        local replaceopt = cond(`num' == 0, "replace", "")

        estimates restore mar_`trainvar'_`num'

        outreg2 using "$OUTPUT/Table_S2_`trainvar'", ///
            word `replaceopt' label ///
            ctitle("`gender'") ///
            stats(coef se pval) ///
            alpha(0.001, 0.01, 0.05) ///
            symbol(***, **, *) ///
            dec(3)
    }
}

// -----------------------------------------------------------------------------
**# Table S3: Within-category gender differences (female minus male)
// -----------------------------------------------------------------------------

foreach trainvar in `train_vol' `train_emp' `train_oft' {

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
}

* Export gender differences by accumulation category (Table S3)
local train_all cat_OJT_vol cat_OJT_comp_emp cat_OFT

foreach trainvar of local train_all {

    levelsof `trainvar', local(levels)

    local first = 1

    foreach k of local levels {
        if `k' != 0 {

            estimates restore d_`trainvar'_Q`k'

            local replaceopt = cond(`first' == 1, "replace", "")

            outreg2 using "$OUTPUT/Table_S3_`trainvar'", ///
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

// -----------------------------------------------------------------------------
**# Table S4: Pairwise differences in gender gaps (Q1 minus higher category)
// -----------------------------------------------------------------------------

foreach trainvar in `train_vol' `train_emp' `train_oft' {

    levelsof `trainvar', local(levels)

    foreach k of local levels {
        if `k' > 1 {

            estimates restore `marginsname'

            nlcom d_1_`k'_`trainvar': ///
                ( ///
                    _b[1.`trainvar':1.female] - ///
                    _b[1.`trainvar':0bn.female] ///
                ) ///
                - ///
                ( ///
                    _b[`k'.`trainvar':1.female] - ///
                    _b[`k'.`trainvar':0bn.female] ///
                ), post

            estimates store d_`trainvar'_Q1_Q`k'
            estimates save "$OUTPUT/d_`trainvar'_Q1_Q`k'.ster", replace
        }
    }
}

* Export pairwise comparisons of gender differences (Table S4)
foreach trainvar of local train_all {

    levelsof `trainvar', local(levels)

    local first = 1

    foreach k of local levels {
        if `k' > 1 {

            estimates restore d_`trainvar'_Q1_Q`k'

            local replaceopt = cond(`first' == 1, "replace", "")

            outreg2 using "$OUTPUT/Table_S4_`trainvar'", ///
                word `replaceopt' label depvar ///
                ctitle("Q1 vs. Q`k'") ///
                stats(coef se pval) ///
                alpha(0.001, 0.01, 0.05) ///
                symbol(***, **, *) ///
                dec(3)

            local first = 0
        }
    }
}

// -----------------------------------------------------------------------------
**# Figure 1: AMEs of cumulative further training on gross hourly wages by gender
// -----------------------------------------------------------------------------

coefplot    (mar_cat_jr_0,           msymbol(O) mcolor(gs5)     msize(small) ciopts(lcolor(gs5)     lwidth(vthin))) ///
            (mar_cat_OJT_vol_0,      msymbol(O) mcolor(gs7)     msize(small) ciopts(lcolor(gs7)     lwidth(vthin))) ///
            (mar_cat_OFT_0,          msymbol(O) mcolor(gs9)     msize(small) ciopts(lcolor(gs9)     lwidth(vthin))) ///
            (mar_cat_OJT_comp_emp_0, msymbol(O) mcolor(gs11)    msize(small) ciopts(lcolor(gs11)    lwidth(vthin))), bylabel(Male)  ///
    ||      (mar_cat_jr_1,           msymbol(O) mcolor(gs5)     msize(small) ciopts(lcolor(gs5)     lwidth(vthin))) ///
            (mar_cat_OJT_vol_1,      msymbol(O) mcolor(gs7)     msize(small) ciopts(lcolor(gs7)     lwidth(vthin))) ///
            (mar_cat_OFT_1,          msymbol(O) mcolor(gs9)     msize(small) ciopts(lcolor(gs9)     lwidth(vthin))) ///
            (mar_cat_OJT_comp_emp_1, msymbol(O) mcolor(gs11)    msize(small) ciopts(lcolor(gs11)    lwidth(vthin))), bylabel(Female)  ///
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
            name(Figure_1, replace)

graph save Figure_1 "$OUTPUT/Figure_1.gph", replace
graph export "$OUTPUT/Figure_1.eps", name(Figure_1) replace
graph export "$OUTPUT/Figure_1.png", name(Figure_1) width(3000) replace

// -----------------------------------------------------------------------------
**# Figure 2: Gender differences in AMEs of cumulative further training
// -----------------------------------------------------------------------------

coefplot    (d_cat_jr_Q1,           msymbol(O) mcolor(gs5)      msize(small) ciopts(lcolor(gs5)     lwidth(vthin))) ///
            (d_cat_jr_Q2,           msymbol(O) mcolor(gs5)      msize(small) ciopts(lcolor(gs5)     lwidth(vthin))) ///
            (d_cat_jr_Q3,           msymbol(O) mcolor(gs5)      msize(small) ciopts(lcolor(gs5)     lwidth(vthin))) ///
            (d_cat_jr_Q4,           msymbol(O) mcolor(gs5)      msize(small) ciopts(lcolor(gs5)     lwidth(vthin))) ///
            (d_cat_OJT_vol_Q1,      msymbol(O) mcolor(gs7)      msize(small) ciopts(lcolor(gs7)     lwidth(vthin))) ///
            (d_cat_OJT_vol_Q2,      msymbol(O) mcolor(gs7)      msize(small) ciopts(lcolor(gs7)     lwidth(vthin))) ///
            (d_cat_OJT_vol_Q3,      msymbol(O) mcolor(gs7)      msize(small) ciopts(lcolor(gs7)     lwidth(vthin))) ///
            (d_cat_OJT_vol_Q4,      msymbol(O) mcolor(gs7)      msize(small) ciopts(lcolor(gs7)     lwidth(vthin))) ///
            (d_cat_OFT_Q1,          msymbol(O) mcolor(gs9)      msize(small) ciopts(lcolor(gs9)     lwidth(vthin))) ///
            (d_cat_OFT_Q2,          msymbol(O) mcolor(gs9)      msize(small) ciopts(lcolor(gs9)     lwidth(vthin))) ///
            (d_cat_OFT_Q3,          msymbol(O) mcolor(gs9)      msize(small) ciopts(lcolor(gs9)     lwidth(vthin))) ///
            (d_cat_OJT_comp_emp_Q1, msymbol(O) mcolor(gs11) msize(small) ciopts(lcolor(gs11)    lwidth(vthin))) ///
            (d_cat_OJT_comp_emp_Q2, msymbol(O) mcolor(gs11) msize(small) ciopts(lcolor(gs11)    lwidth(vthin))) ///
            (d_cat_OJT_comp_emp_Q3, msymbol(O) mcolor(gs11) msize(small) ciopts(lcolor(gs11)    lwidth(vthin))) ///
            (d_cat_OJT_comp_emp_Q4, msymbol(O) mcolor(gs11) msize(small) ciopts(lcolor(gs11)    lwidth(vthin))) ///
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
            name(Figure_2, replace)

graph save Figure_2 "$OUTPUT/Figure_2.gph", replace
graph export "$OUTPUT/Figure_2.eps", name(Figure_2) replace
graph export "$OUTPUT/Figure_2.png", name(Figure_2) width(3000) replace
