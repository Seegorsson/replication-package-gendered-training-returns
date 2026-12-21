/*------------------------------------------------------------------------------
Title:   Gendered Returns to Further Training: Can Non-Formal Training Help
         Close the Gender Pay Gap?
Journal: European Sociological Review
Authors: Marco Seegers and Martin Ehlert

Replication package: Course preparation and multiple imputation
Data:    NEPS, Starting Cohort 6 (Adults), Scientific Use File 16.0.0
         DOI: https://doi.org/10.5157/NEPS:SC6:16.0.0
------------------------------------------------------------------------------*/

version 18.0

// -----------------------------------------------------------------------------
**# 1. Prepare further training records
// -----------------------------------------------------------------------------

neps: use "FurtherEducation", clear

* Construct monthly course dates; wave 1 (ALWA) is not comparable.

* Some dates are derived from interview and spell information (tx28201).

foreach var of varlist tx2821y tx2821m tx2822y tx2822m {
    replace `var' = missing() if `var' == -55
}
gen start=ym(tx2821y, tx2821m)
format start %tm
gen ende=ym(tx2822y, tx2822m)
format ende %tm
order start ende, after (tx28200)
keep if start < . & ende < .

drop if wave == 1

* Attach interview date from CohortProfile.
preserve
neps: use ID_t wave tx8601y tx8601m using "CohortProfile", clear
drop if wave == 1

gen interv=ym(tx8601y, tx8601m) // interview date in each wave
format interv %tm

tempfile intd
save `intd'
restore
merge m:1 ID_t wave using `intd', ///
    keepusing(interv) keep(master match) nogen

* Inspect courses with irregular end dates; retain them as in the original specification.

tab tx2822y wave, mis
gen timegap = interv-ende if interv!=. & ende!=.
fre timegap

* Inspect time gaps by source and wave.

fre timegap if tx28200 == 31 & wave == 2

fre timegap if tx28200 == 35

tabstat timegap if tx28200 ==24, by(wave)

drop tx2822c tx28202_R tx28204 tx2821m tx2821y tx2822m tx2822y timegap

// -----------------------------------------------------------------------------
**# 2. Merge supplementary course information
// -----------------------------------------------------------------------------

* Attach course motivation, timing and employer funding from spFurtherEdu2.
* Course identifiers may be missing for vocational training records; use m:1.
neps: merge m:1 ID_t course using "spFurtherEdu2"

drop if _merge==2
drop _merge

* From wave 11, harmonise missing codes and update course characteristics using spFurtherEdu1.

foreach var in 9040 9041 9042 9043 2043 {
    replace t27`var'=.m if t27`var'==-54
}
preserve
neps: use "spFurtherEdu1", clear

drop if wave<11 // information only to be added for courses from wave 11 on

replace t272043 = t272043_v1 if wave==11
recode t272043 (2 = 4)
label def de5626ext1 3 "beides, Teilnahmebescheinigung und anerkannte Lizenz", modify
label val t272043 de5626ext1

tempfile fe1
save `fe1'
restore
merge m:1 ID_t wave course using `fe1', ///
    keepusing(t279040 t279041 t279042 t279043 t272043) gen(_mergewb) update // update variables in FurtherEducation if wave>=11

assert _mergewb!=2 // assert m:1-merge worked well
drop _mergewb

* From wave 11, reshape spCourses to long format and update course characteristics.
preserve
neps: use "spCourses", clear

bys ID_t wave: gen n =_n
keep ID_t wave t279030_w* t279031_w* t279032_w* t279033_w* t272043_w* course_w* n
reshape long t279030_w t279031_w t279032_w t279033_w t272043_w course_w, i(ID_t wave n) j(course_nr)
drop if course_w==. // course_w missing when no (further) course reported

rename course_w course // rename for merging
rename t279030_w t279040
rename t279031_w t279041
rename t279032_w t279042
rename t279033_w t279043
rename t272043_w t272043

drop if wave<11

tempfile co
save `co'
restore
merge m:1 ID_t wave course using `co', ///
    keepusing(t279040 t279041 t279042 t279043 t272043) gen(_mergeco) keep(master match match_update) update

assert _mergeco!=2
drop _mergeco

label language en

// -----------------------------------------------------------------------------
**# 3. Classify training participation
// -----------------------------------------------------------------------------

* Distinguish private and job-related training; classify mixed motives as job-related.

gen jobrelated = .
replace jobrelated = 0 if t279040==2
replace jobrelated = 1 if t279040==1 | t279040==3 // "both" = job-related

label var jobrelated "classfification of further education courses"
label def format_fe 0 "private course" 1 "job-related course"
label val jobrelated format_fe

* Before wave 11, detailed course information covers only a subset of courses. Use spell context where motivation is missing.

preserve
neps: use "spCourses", clear

bys ID_t wave: gen n =_n
keep ID_t wave course_w* n sptype
reshape long course_w, i(ID_t wave n) j(course_nr)
drop if course_w==. // course_w missing when no (further) course reported

rename course_w course // rename for merging

tempfile co2
save `co2'
restore
merge m:1 ID_t wave course using `co2',	keepusing(sptype) keep(master match) gen(_mergeco2)

assert _mergeco2!=2

* Classify courses in vocational training, employment or unemployment as job-related when motivation is missing.
generate jobrelated_g = jobrelated
replace jobrelated_g=1 if tx28200==24 & jobrelated==. // courses stated as vocational training
replace jobrelated_g=1 if tx28200==35 & inlist(sptype,24,26,27) & jobrelated==.
label val jobrelated_g format_fe

* Classify employer-sponsored training using working-time and cost information.

gen firmsponsored = .
replace firmsponsored = 1 if jobrelated_g==1 & (inlist(t279044,1,2) | inlist(t279046,1,2))
* Employer sponsorship includes partial coverage of time or costs.
replace firmsponsored = 0 if jobrelated_g==1 & t279044==3 & t279046==3

label var firmsponsored "classification of job-related courses"
label def format_fs 1 "firm-sponsored" 0 "non-firm-sponsored"
label val firmsponsored format_fs

* Classify mandatory courses and whether the employer mandated them.
mvdecode t279042 t279046 t279043, mv(-98 -97)

recode t279042 (2 = 0) (.m=.), gen(compulsory)
recode t279043 (2 3 = 0), gen(compulsory_emp)

replace compulsory_emp = . if compulsory == .
replace compulsory_emp = 0 if compulsory == 0

mvdecode tx28203, mv(-55)
drop if tx28203==0

// -----------------------------------------------------------------------------
**# 4. Reconstruct unrecorded courses
// -----------------------------------------------------------------------------

neps: merge m:1 ID_t wave splink using "spCourses", ///
    keepusing(t271000 t271001 sptype) keep(master match) nogen

* Compare the recorded and reported courses per spell (course-module limit: three until wave 9, five thereafter).

bys ID_t wave splink: gen n = _N
gen x = n != t271000 if !mi( t271000)
bys ID_t wave splink: gen x1 = x if _n == 1
tab x1 sptype, col

gen diff = t271000 - n
sum diff if sptype == 26 & x1 == 1, d

drop diff x1 x n

* Add up to two course records per spell to recover unrecorded participation.

bys ID_t wave splink: egen total_time = total(tx28203) if tx28200 == 35

bys ID_t wave splink: gen total_kursmodul = _N if tx28200 == 35

gen timediff = t271001 - total_time

* Do not add courses if less than one reported hour remains.

replace t271000 = total_kursmodul if timediff < 1

gen mehrkurse = t271000 > total_kursmodul

gen kursdiff = t271000 - total_kursmodul

recode kursdiff (3/max = 2), gen( kursdiff_max2)

bys ID_t wave splink: gen n = _n

replace kursdiff_max2 = . if n > 1

drop n

* Expand the number of records and initialise unrecorded characteristics.
expand kursdiff_max2 + 1, gen(addkurs)

sort ID_t wave splink course

foreach var of varlist number course t323510-t272043 ///
    jobrelated jobrelated_g firmsponsored compulsory compulsory_emp t271000 t271001 {
    replace `var' = . if addkurs == 1
 }

sort ID_t wave splink course

* Divide the remaining duration by the number of unrecorded courses (minimum one hour per added course).
gen avg_addkurslength = timediff / kursdiff

recode avg_addkurslength (min/1 = 1)

replace tx28203 = avg_addkurslength if addkurs == 1

* Assign course identifiers to added records.

bys ID_t wave (course number): replace course = course[_n-1]+1 if course == . & _n>1

* Private courses are not employer-sponsored.
replace firmsponsored = 0 if jobrelated_g==0

* Construct person-wave training indicators and their lags and leads for imputation.
preserve

foreach var of varlist jobrelated_g firmsponsored compulsory compulsory_emp {
        bys ID_t wave: egen total_`var' = total(`var')
        }
recode total_jobrelated_g total_firmsponsored total_compulsory total_compulsory_emp (1/max=1)
bys ID_t wave: keep if _n == 1

xtset ID_t wave
foreach var of varlist total_jobrelated_g total_firmsponsored total_compulsory total_compulsory_emp {
    gen l`var' = l.`var'
    }
foreach var of varlist total_jobrelated_g total_firmsponsored total_compulsory total_compulsory_emp {
    gen f`var' = f.`var'
    }

tempfile temp
save `temp'
restore

merge m:1 ID_t wave using `temp', keep(master match) ///
    keepusing(ltotal_jobrelated_g ltotal_firmsponsored ltotal_compulsory ltotal_compulsory_emp ///
    ftotal_jobrelated_g ftotal_firmsponsored ftotal_compulsory ftotal_compulsory_emp ///
    total_jobrelated_g total_firmsponsored total_compulsory total_compulsory_emp) nogen

drop if t279043 == 2 | t279047 == 1 | t279047 == 2 | t272040 == 4 // drop 1,029 courses obligated, (partly) funded or offered by employment agency

keep ID_t wave jobrelated_g firmsponsored compulsory compulsory_emp ///
    ltotal_jobrelated_g ltotal_firmsponsored ltotal_compulsory ltotal_compulsory_emp ///
    ftotal_jobrelated_g ftotal_firmsponsored ftotal_compulsory ftotal_compulsory_emp ///
    tx28200 tx28203

// -----------------------------------------------------------------------------
**# 5. Attach covariates for imputation
// -----------------------------------------------------------------------------

* Baseline covariates.
local controls_base ///
    age ///
    wave

* Career dynamics.
local controls_career ///
    tenure ltenure ///
    emp_exp lemp_exp

* Employment characteristics.
local controls_job ///
    monthly_hours_actual lmonthly_hours_actual ///
    fixed_term lfixed_term ///
    public_sector lpublic_sector ///
    occseg loccseg ///
    overtime lovertime

* Household and family context.
local controls_family ///
    yrsedu lyrsedu ///
    hhsize lhhsize ///
    lchildhh14_number

merge m:1 ID_t wave using "$DATANEU/master_total.dta", keep(match) nogen ///
    keepusing( ///
    analytical_sample emptag sptype splink splink_emp migration female ///
    log_hourly_income_actual llog_hourly_income_actual hourly_income_actual lhourly_income_actual ///
    `controls_base' `controls_career' `controls_job' `controls_family' ///
    log_hhinc llog_hhinc hhinc lhhinc ///
    tenure_sq ltenure_sq ///
    emp_exp_sq lemp_exp_sq ///
    support_index lsupport_index ///
    firm_size lfirm_size)

* Shorten lead and lag names for imputation.
rename ftotal* ftot*
rename ltotal* ltot*

* Keep observations with the preliminary analytical-sample indicator.

keep if analytical_sample == 1

save "$DATANEU/imp_FurtherEducation1_inc.dta", replace // 41,512 observations

// -----------------------------------------------------------------------------
**# 6. Multiple imputation by chained equations
// -----------------------------------------------------------------------------

* Run one imputation for each of the 20 original seeds.
foreach num of numlist 10000 10200 10400 10600 10800 11000 11200 11400 11600 11800 ///
    12000 12200 12400 12600 12800 13000 20000 30000 30200 30400 {

    use "$DATANEU/imp_FurtherEducation1_inc.dta", clear

    set seed `num'

    mi set flong

    mi register imputed tx28203 jobrelated_g compulsory firmsponsored compulsory_emp ///
        ltot_jobrelated_g ltot_compulsory ltot_firmsponsored ltot_compulsory_emp ///
        ftot_jobrelated_g ftot_compulsory ftot_firmsponsored ftot_compulsory_emp ///
        log_hourly_income_actual llog_hourly_income_actual hourly_income_actual lhourly_income_actual ///
        log_hhinc llog_hhinc hhinc lhhinc ///
        emp_exp emp_exp_sq lemp_exp lemp_exp_sq ///
        tenure tenure_sq ltenure ltenure_sq ///
        fixed_term lfixed_term ///
        public_sector lpublic_sector ///
        loccseg ///
        monthly_hours_actual lmonthly_hours_actual ///
        yrsedu lyrsedu ///
        hhsize lhhsize ///
        overtime lovertime ///
        support_index lsupport_index ///
        firm_size lfirm_size ///
        migration

    * Inspect missingness and register complete covariates.
    misstable summarize, all
    mi register regular ID_t wave splink sptype splink_emp emptag age female tx28200 lchildhh14_number analytical_sample
    mi describe
    disp "DateTime: $S_DATE $S_TIME"

    set more off
    mi impute chained ///
        (ologit) firm_size lfirm_size ///
        (pmm, knn(3)) tx28203 ///
        log_hourly_income_actual llog_hourly_income_actual hourly_income_actual lhourly_income_actual ///
        log_hhinc llog_hhinc hhinc lhhinc ///
        monthly_hours_actual lmonthly_hours_actual ///
        emp_exp emp_exp_sq lemp_exp lemp_exp_sq ///
        tenure tenure_sq ltenure ltenure_sq ///
        yrsedu lyrsedu ///
        hhsize lhhsize ///
        support_index lsupport_index ///
        (logit) jobrelated_g compulsory ltot_jobrelated_g ltot_compulsory ftot_jobrelated_g ftot_compulsory ///
        public_sector lpublic_sector fixed_term lfixed_term migration ///
        (logit, cond(if compulsory == 1)) compulsory_emp ///
        (logit, cond(if jobrelated_g == 1)) firmsponsored ///
        (logit, cond(if ftot_jobrelated_g == 1)) ftot_firmsponsored ///
        (logit, cond(if ltot_jobrelated_g == 1)) ltot_firmsponsored ///
        (mlogit) loccseg overtime lovertime ///
        =  i.tx28200 c.age##c.age i.wave i.female##i.lchildhh14_number ///
        , add(1) augment report savetrace("$DATANEU/imp_diagnostics_`num'.dta", replace detail) noisily

    gen seed = `num'

    save "$DATANEU/imp_FurtherEducation1_inc_`num'.dta", replace

}
