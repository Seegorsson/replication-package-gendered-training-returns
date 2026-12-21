/*------------------------------------------------------------------------------
Title:   Gendered Returns to Further Training: Can Non-Formal Training Help
         Close the Gender Pay Gap?
Journal: European Sociological Review
Authors: Marco Seegers and Martin Ehlert

Replication package: Master script: data preparation and analysis pipeline
Data:    NEPS, Starting Cohort 6 (Adults), Scientific Use File 16.0.0
         DOI: https://doi.org/10.5157/NEPS:SC6:16.0.0
Software: Stata 18

Inputs:  NEPS SC6 download version 16.0.0
Outputs: master_total.dta, master_sample.dta; subsequent replication outputs
Local paths as in the original master; optional full run from the do-file folder.
Required: neps (NEPS Stata tools), fre, copydesc, tab2 (schemepack).
Analysis scripts check their own additional dependencies.
------------------------------------------------------------------------------*/

// -----------------------------------------------------------------------------
**# 1. Configuration
// -----------------------------------------------------------------------------

version 18.0
clear all
macro drop _all
set seed 22101993
set maxvar 100000
set scrollbufsize 600000
set more off

* Use the original graph settings.
graph set window fontface "Georgia"
set scheme tab2, perm

* Original local data paths.
global TEMP     "G:\Meine Ablage\11_Data_Methods_Software\Datasets\NEPS\Retrieval\Gendered_training_returns\temporary"
global DATANEU  "G:\Meine Ablage\11_Data_Methods_Software\Datasets\NEPS\Retrieval\Gendered_training_returns"
global OUTPUT    "G:\Meine Ablage\11_Data_Methods_Software\Datasets\NEPS\Retrieval\Gendered_training_returns\output"

* Optional full run: start from the folder containing the do-files.
global CODE       "`c(pwd)'"
global RUN_FULL   0

foreach cmd in neps fre copydesc {
    capture which `cmd'
    if _rc {
        display as error "Required Stata command not installed: `cmd'"
        exit 199
    }
}

neps set study SC6
neps set level D
neps set version 16.0.0
neps set language en

neps set directory "G:\Meine Ablage\11_Data_Methods_Software\Datasets\NEPS\SC6_D_16-0-0\Stata14"

* Inspect the cohort and panel structure (diagnostic only).
neps: use "CohortProfile", clear
keep if tx80220 == 1
xtset ID_t wave
fre wave
xtdesc

// -----------------------------------------------------------------------------
**# 2. Merge NEPS source files
// -----------------------------------------------------------------------------

// -----------------------------------------------------------------------------
**# 2.1 Biography and interview dates
// -----------------------------------------------------------------------------

neps: use "Biography", clear
label language en

gen start_date = ym(starty, startm)
gen end_date   = ym(endy, endm)
format start_date %tm
format end_date   %tm

* Exclude spells with missing dates.
drop if missing(start_date) | missing(end_date)

preserve

* Attach interview dates from wave 2 onwards.
neps: use ID_t wave tx8601m tx8601y using "CohortProfile", clear
label language en
drop if wave == 1

gen interview_month = tx8601m
gen interview_year  = tx8601y
gen interview_date  = ym(interview_year, interview_month)
format interview_date %tm
drop tx8601m tx8601y interview_year interview_month

reshape wide interview_date, i(ID_t) j(wave)
tempfile interview_wide
save `interview_wide'

restore

merge m:1 ID_t using `interview_wide', keep(match) nogen

egen first_interview_date = rowmin(interview_date2-interview_date16)
format first_interview_date %tm

* Expand spells to monthly records.
gen spell_duration_months = end_date - start_date + 1
expand spell_duration_months

sort ID_t splink
bys ID_t splink: gen mindex = _n - 1
gen month = start_date + mindex
format month %tm
drop mindex

* Restrict months to the period beginning 12 months before the first interview.
drop if month < first_interview_date - 12

* Resolve overlapping spells by main/secondary status, spell type and spell ID.
bys ID_t month (spms sptype splink): gen spell_rank = _n
keep if spell_rank == 1

* Identify the month after each interview.
gen post_interview = ///
    interview_date2  + 1 == month | interview_date3  + 1 == month | ///
    interview_date4  + 1 == month | interview_date5  + 1 == month | ///
    interview_date6  + 1 == month | interview_date7  + 1 == month | ///
    interview_date8  + 1 == month | interview_date9  + 1 == month | ///
    interview_date10 + 1 == month | interview_date11 + 1 == month | ///
    interview_date12 + 1 == month | interview_date13 + 1 == month | ///
    interview_date14 + 1 == month | interview_date15 + 1 == month | ///
    interview_date16 + 1 == month

* Assign wave numbers to interview months.
gen wave_temp = .
forval x = 2/16 {
    replace wave_temp = `x' if interview_date`x' == month
}

bys ID_t wave_temp (month): gen is_interview_month = _n == _N

bys ID_t wave_temp: gen wave_length = _N

* Drop records without an assigned wave.
drop if missing(wave_temp)

qui tab sptype, gen(sptype_)

* Count months by spell type within waves.
forval x = 1/9 {
    bys ID_t wave_temp: egen spelltype_total`x' = total(sptype_`x')
}
drop sptype_*

rename spelltype_total1 school_months
rename spelltype_total2 vocprep_months
rename spelltype_total3 voctrain_months
rename spelltype_total4 military_months
rename spelltype_total5 employment_months
rename spelltype_total6 unemployment_months
rename spelltype_total7 parentalleave_months
rename spelltype_total8 gap_months
rename spelltype_total9 missingdata_months

* Retain one record per person-wave.
keep if is_interview_month == 1

replace wave = wave_temp

drop interview_date*

rename month interview_month

drop spell_rank wave_temp is_interview_month first_interview_date

// -----------------------------------------------------------------------------
**# 2.2 Target person, education and background data
// -----------------------------------------------------------------------------

neps: merge 1:1 ID_t wave using "pTarget", ///
    nogen keep(master match) keepusing(t70000y t70000m t700001 t514001 t514002 t514003 t514004 ///
t514005 t514009 t751001_g1 t406000 t724201 t724401 t724501 t320005 ///
t320006 t321305 t320307 t321306 t321301 t321302 t321303 t733001 ///
t733002 t733003  t744001 t744002 t31461a ///
t745001 t745002 t745003 t745004 t271800 t271801 t271802 ///
t271804  t279840_w1 t272802_w1  t279840_w2 t272802_w2 ///
 t279840_w3 t272802_w3 t32405k t32405l t32405m t32405n t32405o ///
t32405p t32405q t32405r t32405s t32406k t32406l t32406m t32406n t32406o ///
 t32406p t32406q t32406r t32406s t324570 t32457k t32457l t32457m t32457n ///
 t32457o t32457p t32457q t32457r t32457s t32457b t32457d t32457e t32457a ///
 t521000 t435000 t435010 t435020 t435040 t435050 t435060 t524200 ///
 t524205 t524204 t418000 t31370a t31370b t31370c th32235 th32236 ///
  t418010  t34005a t34006d t34006e t34006f t31371a t31371b t31371c ///
 t34009a t34009b t34009c t34009d t34009e t34009i t34009j t34009k t34009h t34010f ///
 t34010g t34010h t731101 t73120y t405060 t405060_ha t405060_v1 ///
  t731207 t731301 t731301_ha t731301_v1 t731301_g1 t731301_g2 ///
 t731301_g3 t731302_O t731303 t731303_ha t731303_v1   t731306  ///
 t731308 t731309_O t731310 t731311 t731401 t731402  t731404 th32240 th32241 ///
 t731404_v1 t731405 t731405_ha t731405_v1 t731406_R t731406_D t731406_v1R t731406_v1D t731406_haR ///
 t731406_haD t731407 t700020 t73125y  t405090 t405090_ha t405090_v1  t731257 t731351 t731351_ha t731351_v1 t731351_g1 t731351_g2 t731351_g3 ///
 t731352_O t731353 t731353_ha t731353_v1 t731354_O t731355_O t731356 t731357_O ///
 t731358 t731359_O t731360 t731361 t731451 t73120a t731452  t731454 t731454_v1 t731455 t731455_ha t731455_v1 t731456_R t731456_D ///
 t731456_v1R t731456_v1D t731456_haR t731456_haD t731457 t320435 t320436 t320475 t320476 ///
 t732101 t732102 t741001 t743021 t743022 t743023 t743024 t743025 t743026 t743027 ///
 t743028 t743029 t743030 t743031 t510010 t30261a t30261b t30261c t510011 ///
 t510011_v1 t510012 t510012_v1 t510013 t510013_v1 t510014 t413500 t413500_v1 ///
 t412170 t30261e t30261f t30261i t30261j t30261h t412140  th09241 th28401 th28402 th28403 ///
 th09242 th09243  t321101 t321102 t321103 t320105 t320106 t742001 t510010 t510010 ///
 t418001_g1R t418001_g1R  t418001_g2 t34001e_g1 t418011_g1R t418011_g2 t405070_g1R ///
 t405070_g2 t413100_g1R  t413100_g1R  t413501_g1R t413501_g2  t412171_g1R t412171_g2 ///
 t412141_g1R t412141_g2 t405100_g1R t405100_g2 t413120_g1R t413120_g2 t34001f_g1 ///
 tx20000 tx20001 tx20002 tx20003 t510010_g1 t510011_v1g1 t731403_g1 t731403_g2 t731403_g3 t731403_g4 ///
t731403_g5 t731403_g6 t731403_g7 t731403_g8 t731403_g9 t731403_g14 t731403_g15 t731403_g16 ///
t731453_g1 t731453_g2 t731453_g3 t731453_g4 t731453_g5 t731453_g6 ///
t731453_g7 t731453_g8 t731453_g9 t731453_g14 t731453_g15 t731453_g16)

* Retain birthdates reported in pTarget for subsequent correction.
rename t70000y t70000y_pt
rename t70000m t70000m_pt

rename t510010_g hhinc
mvdecode hhinc, mv(-55)

preserve
neps: use "Education", clear
label language en

mvdecode tx28102 tx28101, mv(-20 -55)

merge m:1 ID_t using `interview_wide', keep(master match) nogen

gen edu_date = ym(datey, datem)
format edu_date %tm

* Assign educational status as of each interview.
forval w = 2/16 {
    gen tag`w' = edu_date <= interview_date`w' & interview_date`w' != .
    bys ID_t tag`w' (edu_date): gen casmin`w' = tx28101[_N] if tag`w' == 1
    bys ID_t tag`w' (edu_date): gen yrsedu`w' = tx28102[_N] if tag`w' == 1
    bys ID_t tag`w' (edu_date): gen isced`w'  = tx28103[_N] if tag`w' == 1
}

bys ID_t (number): gen obsindex = _n
keep if obsindex == 1
drop obsindex tag* interview_date* edu_date

reshape long casmin yrsedu isced, i(ID_t) j(wave)

label values casmin de1957
label values isced de1980

tempfile edu
save `edu'
restore

merge 1:1 ID_t wave using `edu', ///
    keepusing(casmin yrsedu isced) keep(master match) nogen

* Merge basic background data and calculate age.

neps: merge m:1 ID_t using "Basics", ///
    keepusing(t70000y t70000m tx29003 tx29505 tx29705 tx29004 tx28101 ///
              tx28103 tx29005) keep(master match) nogen
label language en

mvdecode t70000y t70000m, mv(-97 -98 -55)

replace t70000y = t70000y_pt if missing(t70000y)
replace t70000m = t70000m_pt if missing(t70000m)

gen birth_date = ym(t70000y, t70000m)
format birth_date %tm

gen age_in_months     = interview_month - birth_date
gen age_in_months_adj = age_in_months + 1    // Ensure minimum duration is 1

gen age = age_in_months_adj / 12
label variable age "Age at time of interview (years)"

drop birth_date age_in_months age_in_months_adj

* Merge survey information, interview dates and weights.

neps: merge m:1 ID_t wave using "Methods", ///
    keepusing(cohort wave tx80101 tx80102 tx80103 tx80107) ///
    keep(master match) nogen
label language en

neps: merge m:1 ID_t wave using "CohortProfile", ///
    keepusing(ID_t wave tx8601d tx8601m tx8601y) ///
    keep(master match) nogen
label language en

drop interview_month

gen interview_day   = tx8601d
gen interview_month = tx8601m
gen interview_year  = tx8601y
drop tx8601*

neps: merge m:1 ID_t using "Weights", ///
    keep(master match) nogen

// -----------------------------------------------------------------------------
**# 2.3 Cumulative employment experience
// -----------------------------------------------------------------------------

preserve
neps: use "spEmp", clear
label language en

* Retain harmonised employment episodes.
keep if subspell == 0

gen emp_start = ym(ts2311y_g1, ts2311m_g1)
gen emp_end   = ym(ts2312y_g1, ts2312m_g1)
format emp_start emp_end %tm

* Exclude spells with missing or invalid dates.
drop if missing(emp_start) | missing(emp_end)
drop if emp_end < emp_start

keep ID_t wave splink emp_start emp_end

gsort ID_t emp_start -emp_end
by ID_t: gen spell_id = _n

gen duration = emp_end - emp_start + 1

* Expand to monthly employment records.
expand duration
drop duration
sort ID_t spell_id

bys ID_t spell_id: gen month_index = _n
gen month = .
format month %tm
label variable month "Monthly spell (since Jan 1960)"

replace month = emp_start if month_index == 1
replace month = month[_n-1] + 1 if ID_t == ID_t[_n-1] & spell_id == spell_id[_n-1]
drop month_index

* Retain one record per person and month.
sort ID_t month emp_start
by ID_t month: keep if _n == 1

gen employed = 1

save "$TEMP/temp_emp.dta", replace

* Attach interview dates and calculate cumulative months worked.

neps: use ID_t wave tx8601m tx8601y using "CohortProfile", clear
label language en

gen interview_date = ym(tx8601y, tx8601m)
format interview_date %tm
keep ID_t wave interview_date

reshape wide interview_date, i(ID_t) j(wave)
tempfile interview_wide
save `interview_wide'

use "$TEMP/temp_emp.dta", clear
merge m:1 ID_t using `interview_wide', keep(master match) nogen

forval w = 1/16 {
    bys ID_t: egen emp_months`w' = total(employed) if interview_date`w' >= month & interview_date`w' != .
    label variable emp_months`w' "Months employed prior to wave `w'"
}

* Reshape cumulative experience to person-wave format.
bys ID_t: keep if _n == 1
keep ID_t emp_months*

reshape long emp_months, i(ID_t) j(wave)
rename emp_months emp_exp
label variable emp_exp "Cumulative months of employment before interview"

tempfile emp_experience
save `emp_experience'
restore

merge 1:1 ID_t wave using `emp_experience', keep(master match) nogen

// -----------------------------------------------------------------------------
**# 2.4 Current employment and job characteristics
// -----------------------------------------------------------------------------

preserve
neps: use "spEmp", clear
label language en

neps: merge m:1 ID_t wave using "CohortProfile", keepusing(tx8601y tx8601m) keep(match)
gen interview_date = ym(tx8601y, tx8601m)
gen interview_date_num = ym(tx8601y, tx8601m)
format interview_date %tm
rename tx8601y inty
rename tx8601m intm

* Exclude harmonised spells from the job-level analysis.
drop if inlist(spstat, 30, 31)

* Take stable job characteristics from the first subspell.
foreach var of varlist ts23201_g1-ts23201_g9 ts23201_g14 ts23201_g16 ts23203 ts23204_ha ts23218 ///
                     ts23219_g1 ts23233 ts23234 ts23236 ts23240_g1 ts23241 ts23243-ts23310 {
    bys ID_t spell (subspell): replace `var' = `var'[1]
}

mvdecode ts23241 ts23241, mv(-98)

* Recode establishment-level training indicators.

recode ts23229 ts23230 ts23231 ts23232 ts23233 ts23234 (2 = 0) (-54 -97 -98 = .)

label define wb_agreement  0 "No agreement"      1 "Training agreement"
label define wb_planning   0 "No planning"       1 "Training planning"
label define wb_financing  0 "No support"        1 "Training financing"
label define wb_responsib  0 "No responsible"    1 "Training responsible"

label variable ts23229 "Training agreement in company"
label variable ts23230 "Training planning in company"
label variable ts23231 "Training financing by company"
label variable ts23232 "Training responsible entity in company"

label values ts23229 wb_agreement
label values ts23230 wb_planning
label values ts23231 wb_financing
label values ts23232 wb_responsib

* Carry training indicators forward within spells.
foreach var of varlist ts23229 ts23230 ts23231 ts23232 {
    replace `var' = . if subspell == 0 & spgen == 1
    bysort ID_t splink (subspell): replace `var' = `var'[_n-1] if missing(`var') & !missing(`var'[_n-1])
}

rename ts23243 establishment_size
mvdecode establishment_size, mv(-54 -97 -98)

* Retain establishment continuity information across subspells.
bys ID_t spell (subspell): replace ts23244 = ts23244[_N]

bys ID_t spell (subspell): gen employment_type = ts23910[1]

* Retain active employment episodes at interview.
drop if ts2312c == .

* Identify multiple job holding and working-time status.
sort ID_t wave
by ID_t wave: gen job_count = _N

gen main_job     = (spms == 1)
gen secondary_job = (spms == 2)
gen cancelled_job = (spms == -20)

gen multiple_jobs = job_count > 1
label define multi_lbl 1 "Multiple employment" 0 "Single employment"
label values multiple_jobs multi_lbl
label variable multiple_jobs "Multiple job holding"

gen part_time = .
replace part_time = 1 if ts23221 == 2 & job_count == 1
replace part_time = 0 if ts23221 == 1 & job_count == 1
replace part_time = 0 if job_count > 1
label define pt_lbl 1 "Part-time" 0 "Full-time"
label values part_time pt_lbl
label variable part_time "Part-time employment"

* Prepare working hours for ranking jobs.
recode ts23223 (-21 = 0) (20 = 90) (-98 -97 -55 = .), gen(working_hours_sort)
recode ts23223 (-20 = 91)

* Identify fixed-term and permanent contracts.
gen fixed_term = .
replace fixed_term = 1 if ts23310 == 1
replace fixed_term = 0 if ts23310 == 2 | (ts23310 == 1 & ts23320 == 1)
bys ID_t splink (wave): replace fixed_term = 0 if fixed_term[_n-1] == 0
label variable fixed_term "Fixed-term contract"
label define fixedlbl 1 "Fixed-term" 0 "Permanent"
label values fixed_term fixedlbl

* Classify occupational status.
mvdecode ts23203, mv(-98 = . \ -97 = .)
gen occ_status = .
replace occ_status = 1 if inlist(ts23203, 1, 2, 8)
replace occ_status = 2 if inlist(ts23203, 3, 4)
replace occ_status = 3 if inlist(ts23203, 5, 6, 7)
label variable occ_status "Occupational status"
label define occlbl 1 "Employee" 2 "Civil servant" 3 "Self-employed"
label values occ_status occlbl

* Classify overtime compensation.
recode ts23225 (1=1) (2/3=2) (4=3), gen(overtime)
replace overtime = 0 if ts23224 == 2
mvdecode overtime, mv(-54 -97 -98)
label define OVERTIME 0 "No overtime" 1 "compensated: paid leave" 2 "compensated: (partly) paid" 3 "not compensated"
label values overtime OVERTIME
label variable overtime "Overtime"

* Calculate job tenure in months.
gen spell_start = ym(ts2311y_g1, ts2311m_g1)
gen spell_end   = ym(ts2312y_g1, ts2312m_g1)
gen tenure = spell_end - spell_start + 1
format spell_start spell_end %tm
label variable tenure "Duration of current employment spell (months)"

* Select the main job using working hours, tenure and spell ID.

gen reverse_spell_order = 1 - spell
recode working_hours_sort . = 0
recode tenure . = 0, gen(tenure_sort)
recode employment_type (2 3 = 0) (nonmiss = 1)

bys ID_t wave (working_hours_sort tenure_sort reverse_spell_order): gen keep_flag = _N
bys ID_t wave (working_hours_sort tenure_sort reverse_spell_order): gen keep_rank = _n
keep if keep_flag == keep_rank
drop keep_flag keep_rank

rename splink splink_emp

keep ID_t wave splink_emp main_job secondary_job cancelled_job multiple_jobs part_time ///
     fixed_term occ_status overtime ts23251 ts23241 ts23237_g2 ///
     ts23203 ts23201_g1-ts23201_g9 ts23212 ts23222 ts23224 ts23229-ts23234 ts23240_g1 ///
     establishment_size ts23310 ts23320 ts23235 ts23410 ts23510 ts23224 ts23225 ///
     ts23226 ts23227 ts2311m ts2311y ts2312m ts2312y ts2312c ts2311m_g1 ts2311y_g1 ///
     ts2312m_g1 ts2312y_g1 ts2312c_g1 ts23204_ha tenure ts23244 ///
     ts23219 ts23223_g1 ts23553 ts23510_g1

tempfile emp
save `emp'
restore

merge 1:1 ID_t wave using `emp', keep(master match)
gen emp_spell_available = (_merge == 3)
drop _merge

// -----------------------------------------------------------------------------
**# 2.5 Other life-course episodes
// -----------------------------------------------------------------------------

* Gap spells.
preserve
neps: use "spGap", clear
keep if ts2912c == 1

* Prioritise harmonised spells over subspells.
bys ID_t wave spell (subspell): gen tag = _n
keep if tag == 1
drop tag

gen gap_main     = (spms == 1)
gen gap_secondary = (spms == 2)
gen gap_cancelled = (spms == -20)

mvdecode ts2911y ts2911m ts2912y ts2912m, mv(95 -97 -98 = .)
gen gap_start = ym(ts2911y, ts2911m)
gen gap_end   = ym(ts2912y, ts2912m)
format gap_start gap_end %tm
gen gap_duration = gap_end - gap_start

* Keep the longest gap spell, breaking ties by spell ID.
bysort ID_t wave: egen max_gap = max(gap_duration)
drop if gap_duration != max_gap
drop max_gap
bysort ID_t wave: egen min_spell = min(spell)
drop if spell != min_spell
drop min_spell

tempfile gap
save `gap'
restore

merge 1:1 ID_t wave using `gap', keep(master match)
gen gap_spell_present = (_merge == 3)
drop _merge

* Military spells.
preserve
neps: use "spMilitary", clear
keep if ts2112c_g1 == 1
bys ID_t wave spell (subspell): gen tag = _n
keep if tag == 1
drop tag

gen military_main     = (spms == 1)
gen military_secondary = (spms == 2)
gen military_cancelled = (spms == -20)

mvdecode ts2111y_g1 ts2111m_g1 ts2112y_g1 ts2112m_g1, mv(-55 -21 -20 = .)
gen military_start = ym(ts2111y_g1, ts2111m_g1)
gen military_end   = ym(ts2112y_g1, ts2112m_g1)
format military_start military_end %tm
gen military_duration = military_end - military_start

bysort ID_t wave: egen max_military = max(military_duration)
drop if military_duration != max_military
drop max_military
bysort ID_t wave: egen min_spell = min(spell)
drop if spell != min_spell
drop min_spell

tempfile military
save `military'
restore

merge 1:1 ID_t wave using `military', keep(master match)
gen military_spell_present = (_merge == 3)
drop _merge

* Parental leave spells.
preserve
neps: use "spParLeave", clear
keep if ts2712c == 1
bys ID_t wave spell (subspell): gen tag = _n
keep if tag == 1
drop tag

gen parleave_main     = (spms == 1)
gen parleave_secondary = (spms == 2)
gen parleave_cancelled = (spms == -20)

mvdecode ts2711y_g1 ts2711m_g1 ts2712y_g1 ts2712m_g1, mv(-55 -21 -20 = .)
gen parleave_start = ym(ts2711y_g1, ts2711m_g1)
gen parleave_end   = ym(ts2712y_g1, ts2712m_g1)
format parleave_start parleave_end %tm
gen parleave_duration = parleave_end - parleave_start

bysort ID_t wave: egen max_parleave = max(parleave_duration)
drop if parleave_duration != max_parleave
drop max_parleave
bysort ID_t wave: egen min_spell = min(spell)
drop if spell != min_spell
drop min_spell

tempfile parleave
save `parleave'
restore

merge 1:1 ID_t wave using `parleave', keep(master match)
gen parleave_spell_present = (_merge == 3)
drop _merge

* School spells.
preserve
neps: use "spSchool", clear
keep if ts1112c == 1
bys ID_t wave spell (subspell): gen tag = _n
keep if tag == 1
drop tag

gen school_main     = (spms == 1)
gen school_secondary = (spms == 2)
gen school_cancelled = (spms == -20)

mvdecode ts1111y_g1 ts1111m_g1 ts1112y_g1 ts1112m_g1, mv(-55 -21 -20 = .)
gen school_start = ym(ts1111y_g1, ts1111m_g1)
gen school_end   = ym(ts1112y_g1, ts1112m_g1)
format school_start school_end %tm
gen school_duration = school_end - school_start

tempfile school
save `school'
restore

merge 1:1 ID_t wave using `school', keep(master match)
gen school_spell_present = (_merge == 3)
drop _merge

* Unemployment spells.
preserve
neps: use "spUnemp", clear
keep if ts2512c == 1
bys ID_t wave spell (subspell): gen tag = _n
keep if tag == 1
drop tag

gen unemp_main     = (spms == 1)
gen unemp_secondary = (spms == 2)
gen unemp_cancelled = (spms == -20)

mvdecode ts2511y_g1 ts2511m_g1 ts2512y_g1 ts2512m_g1, mv(-55 -21 -20 = .)
gen unemp_start = ym(ts2511y_g1, ts2511m_g1)
gen unemp_end   = ym(ts2512y_g1, ts2512m_g1)
format unemp_start unemp_end %tm
gen unemp_duration = unemp_end - unemp_start

bysort ID_t wave: egen max_unemp = max(unemp_duration)
drop if unemp_duration != max_unemp
drop max_unemp
bysort ID_t wave: egen min_spell = min(spell)
drop if spell != min_spell
drop min_spell

tempfile unemp
save `unemp'
restore

merge 1:1 ID_t wave using `unemp', keep(master match)
gen unemp_spell_present = (_merge == 3)
drop _merge

* Vocational preparation spells.
preserve
neps: use "spVocPrep", clear
keep if ts1312c == 1
bys ID_t wave spell (subspell): gen tag = _n
keep if tag == 1
drop tag

gen vocprep_main     = (spms == 1)
gen vocprep_secondary = (spms == 2)
gen vocprep_cancelled = (spms == -20)

mvdecode ts1311y_g1 ts1311m_g1 ts1312y_g1 ts1312m_g1, mv(-55 -21 -20 = .)
gen vocprep_start = ym(ts1311y_g1, ts1311m_g1)
gen vocprep_end   = ym(ts1312y_g1, ts1312m_g1)
format vocprep_start vocprep_end %tm
gen vocprep_duration = vocprep_end - vocprep_start

tempfile vocprep
save `vocprep'
restore

merge 1:1 ID_t wave using `vocprep', keep(master match)
gen vocprep_spell_present = (_merge == 3)
drop _merge

* Vocational training spells.
preserve
neps: use "spVocTrain", clear
keep if ts1512c == 1

bys ID_t wave spell (subspell): gen tag = _n
keep if tag == 1
drop tag

gen voctrain_main      = (spms == 1)
gen voctrain_secondary = (spms == 2)
gen voctrain_cancelled = (spms == -20)

mvdecode ts1511y_g1 ts1511m_g1 ts1512y_g1 ts1512m_g1, mv(-55 -21 -20 = .)
gen voctrain_start = ym(ts1511y_g1, ts1511m_g1)
gen voctrain_end   = ym(ts1512y_g1, ts1512m_g1)
format voctrain_start voctrain_end %tm
gen voctrain_duration = voctrain_end - voctrain_start

* Rank vocational training spells by qualification, duration and spell ID.
gen abtyp_rank = .
replace abtyp_rank = 1 if ts15221_ha == 17 // PhD
replace abtyp_rank = 2 if ts15221_ha == 1  // Medical specialist
replace abtyp_rank = 3 if ts15221_ha == 16 // University degree
replace abtyp_rank = 4 if ts15221_ha == 3  // Berufsakademie etc.
replace abtyp_rank = 5 if ts15221_ha == 8  // IHK
replace abtyp_rank = 6 if ts15221_ha == 6  // Fachschule
replace abtyp_rank = 7 if ts15221_ha == 9  // Gesellenbrief
replace abtyp_rank = 8 if ts15221_ha == 10 // Other

bysort ID_t wave (abtyp_rank): keep if abtyp_rank == abtyp_rank[1]
bysort ID_t wave (voctrain_duration): keep if voctrain_duration == voctrain_duration[_N]
bysort ID_t wave (spell): keep if spell == spell[1]

tempfile voctrain
save `voctrain'
restore

merge 1:1 ID_t wave using `voctrain', keep(master match)
gen voctrain_spell_present = (_merge == 3)
drop _merge

// -----------------------------------------------------------------------------
**# 2.6 Partnership status
// -----------------------------------------------------------------------------

preserve
neps: use "spPartner", clear

* Identify marriage and partnership status within spells.
gen married_spell = subspell if ts31410 == 1
replace married_spell = . if married_spell == 0 & spstat == 30
bys ID_t partner: egen mar_spell = max(married_spell)

gen has_married = (ts31410 == 1 | ts3141y != .)
bys ID_t partner: egen married = max(has_married)

replace married = 0 if (subspell < mar_spell & mar_spell != .) & subspell != 0

gen cohabiting = (th32360 == 1 | ts3131y != .) & ts31410 != 1 & ts3152y == . & !inlist(ts31510, 1, 3, 4)

gen status = .
replace status = 1 if married == 1 & !inlist(ts31510, 1, 3)
replace status = 2 if married == 1 & inlist(ts31510, 2, 4)
replace status = 3 if status == . & cohabiting == 1
replace status = 4 if t733004 == 1

label define statustyp 1 "married & cohabiting" 2 "married but separated" 3 "cohabiting only" 4 "LAT"
label values status statustyp

* Retain active partners at interview and resolve duplicate spells.
bys ID_t wave: egen max_partner = max(partner)
gen current_partner = (partner == max_partner)

drop if inlist(spstat, 30, 31)
drop if ts3152y != .
keep if current_partner == 1

bysort ID_t wave: gen dup = _N
drop if spstat == 22 & dup == 2
drop dup

tempfile partner
save `partner'
restore

merge 1:1 ID_t wave using `partner', keep(master match)
recode _merge (3 = 1) (nonmiss = 0), gen(partner_spell_present)
drop _merge

// -----------------------------------------------------------------------------
**# 2.7 Harmonise biography and spell records
// -----------------------------------------------------------------------------

foreach var in emp_spell_available gap_spell_present military_spell_present parleave_spell_present ///
              school_spell_present unemp_spell_present vocprep_spell_present voctrain_spell_present {
    replace `var' = 0 if missing(`var')
}

* Reconcile episode types from biography and spell-specific data.
gen sptype_spfiles = 30 if gap_spell_present == 1
replace sptype_spfiles = 29 if parleave_spell_present == 1
replace sptype_spfiles = 27 if unemp_spell_present == 1
replace sptype_spfiles = 26 if emp_spell_available == 1
replace sptype_spfiles = 25 if military_spell_present == 1
replace sptype_spfiles = 24 if voctrain_spell_present == 1
replace sptype_spfiles = 23 if vocprep_spell_present == 1
replace sptype_spfiles = 22 if school_spell_present == 1

label define sptype_spfiles_lbl 22 "School" 23 "VocPrep" 24 "VocTrain" 25 "Military" ///
                                26 "Employment" 27 "Unemployed" 29 "Parental Leave" 30 "Gap"
label values sptype_spfiles sptype_spfiles_lbl

gen episode_mismatch = sptype != sptype_spfiles & !missing(sptype) & !missing(sptype_spfiles)

* Inspect mismatches between the two sources.
tab episode_mismatch

* Retain the biography episode if consistent with a spell record.
gen epispres = sptype == 26 & emp_spell_available == 1 if episode_mismatch == 1
replace epispres = 1 if sptype == 30 & gap_spell_present == 1 & episode_mismatch == 1
replace epispres = 1 if sptype == 29 & parleave_spell_present == 1 & episode_mismatch == 1
replace epispres = 1 if sptype == 27 & unemp_spell_present == 1 & episode_mismatch == 1
replace epispres = 1 if sptype == 25 & military_spell_present == 1 & episode_mismatch == 1
replace epispres = 1 if sptype == 24 & voctrain_spell_present == 1 & episode_mismatch == 1
replace epispres = 1 if sptype == 23 & vocprep_spell_present == 1 & episode_mismatch == 1
replace epispres = 1 if sptype == 22 & school_spell_present == 1 & episode_mismatch == 1

tab epispres

* Correct spell type and dates where the sources disagree.
replace sptype = sptype_spfiles if epispres == 0

foreach num in 22 23 24 25 26 27 29 30 {
    if `num' == 22 {
        local start "ts1111"
        local end   "ts1112"
    }
    else if `num' == 23 {
        local start "ts1311"
        local end   "ts1312"
    }
    else if `num' == 24 {
        local start "ts1511"
        local end   "ts1512"
    }
    else if `num' == 25 {
        local start "ts2111"
        local end   "ts2112"
    }
    else if `num' == 26 {
        local start "ts2311"
        local end   "ts2312"
    }
    else if `num' == 27 {
        local start "ts2511"
        local end   "ts2512"
    }
    else if `num' == 29 {
        local start "ts2711"
        local end   "ts2712"
    }
    else if `num' == 30 {
        local start "ts2911"
        local end   "ts2912"
    }

    replace startm = `start'm if sptype == `num' & epispres == 0
    replace starty = `start'y if sptype == `num' & epispres == 0
    replace endm   = `end'm   if sptype == `num' & epispres == 0
    replace endy   = `end'y   if sptype == `num' & epispres == 0
}

* Define labour force status and its extended classification.
gen labour_status = .
replace labour_status = 1 if sptype == 26  // employed
replace labour_status = 2 if sptype == 27  // unemployed
replace labour_status = 3 if !inlist(sptype, 26, 27)  // not in labour force

label variable labour_status "Labour force status"
label define labourlbl 1 "Employed" 2 "Unemployed" 3 "Inactive"
label values labour_status labourlbl

gen labour_status_ext = labour_status
replace labour_status_ext = 4 if labour_status == 3 & inlist(sptype, 22, 23, 24, 25)
replace labour_status_ext = 5 if labour_status == 3 & sptype == 29
replace labour_status_ext = 3 if labour_status == 2 & ts25205 == 0 & ts25204 == 4

label define labourlbl 4 "Education/Military" 5 "Parental Leave", add
label values labour_status_ext labourlbl

tab labour_status wave, col
tab labour_status_ext wave, col

* Save the merged person-wave data.

save "$TEMP/TEMP0.dta", replace // 129,742 observations

// -----------------------------------------------------------------------------
**# 3. Construct analysis variables
// -----------------------------------------------------------------------------

use "$TEMP/TEMP0.dta", clear // 129,742 observations

// -----------------------------------------------------------------------------
**# 3.1 Preliminary sample eligibility
// -----------------------------------------------------------------------------

* Employment in the current and previous wave.
gen emptag = splink_emp != .

xtset ID_t wave
gen lemptag = l.emptag
gen lsptype = l.sptype

gen flag_emp_prev = 1
replace flag_emp_prev = 0 if wave != 2 & (lemptag == 0 | missing(lemptag))

gen flag_spell_prev = 1
replace flag_spell_prev = 0 if wave != 2 & lsptype != 26

gen flag_emp_current = emptag == 1
gen flag_labour_status = !inlist(labour_status, 2, 3)

* Restrict to dependent employees and eligible employment statuses.
gen flag_occ_status = occ_status == 1
gen flag_no_excluded_status = !inlist(ts23251, 2, 3, 4)

* Restrict age to 24-60 years.
gen flag_age = inrange(age, 24, 60)

* Exclude wave 2 and households reporting zero income.
gen flag_not_wave2 = wave != 2
gen flag_hhinc = hhinc != 0

* Combine eligibility criteria.
gen analytical_sample = ///
    flag_emp_prev == 1 & ///
    flag_spell_prev == 1 & ///
    flag_emp_current == 1 & ///
    flag_labour_status == 1 & ///
    flag_occ_status == 1 & ///
    flag_no_excluded_status == 1 & ///
    flag_age == 1 & ///
    flag_not_wave2 == 1 & ///
    flag_hhinc == 1

label define analytical_sample_lbl 0 "Not in analytical sample" 1 "In analytical sample"
label values analytical_sample analytical_sample_lbl
label var analytical_sample "Indicator for inclusion in the analytical sample"

// -----------------------------------------------------------------------------
**# 3.2 Gross hourly wages
// -----------------------------------------------------------------------------

fre ts23510_g1 ts23219 ts23223_g1 ts23553

* Monthly gross income.

mvdecode ts23510_g1 if analytical_sample == 1, mv(0 = . \ -55 = .)

sum ts23510_g1, d
sum ts23510_g1 if analytical_sample == 1, d

* Cap incomes at the 1st and 99th percentiles of the eligible sample.
gen monthly_gross_income = ts23510_g1

sum ts23510_g1 if analytical_sample == 1, d
local p1 = r(p1)
local p99 = r(p99)

replace monthly_gross_income = `p1' if ts23510_g1 < `p1'
replace monthly_gross_income = `p99' if ts23510_g1 > `p99' & !mi(ts23510_g1)

label var monthly_gross_income "Monthly gross income"

fre monthly_gross_income
sum monthly_gross_income, d

* Actual weekly working hours.
* Retain all waves for lag construction; derive caps from the eligible sample.

fre ts23223_g1 if analytical_sample == 1
mvdecode ts23223_g1 if analytical_sample == 1, mv(-20 -21 -54 -55 -97 -98)
sum ts23223_g1 if analytical_sample == 1, d

gen work_hours_actual = ts23223_g1

sum ts23223_g1, d

sum ts23223_g1 if analytical_sample == 1, d
local p1 = r(p1)
local p99 = r(p99)

replace work_hours_actual = `p1' if ts23223_g1 < `p1'
replace work_hours_actual = `p99' if ts23223_g1 > `p99' & !mi(ts23223_g1)

fre work_hours_actual
sum work_hours_actual, d

label variable work_hours_actual "Actual weekly working hours"

* Convert weekly to monthly hours using the original factor of 4.23.
gen monthly_hours_actual = work_hours_actual * 4.23 ///
    if !missing(work_hours_actual)

label variable monthly_hours_actual ///
    "Monthly working hours (actual)"

gen hourly_income_actual = (monthly_gross_income / monthly_hours_actual)

label variable hourly_income_actual ///
    "Gross hourly wage (based on actual working hours)"

gen log_hourly_income_actual = ln(hourly_income_actual)

label variable log_hourly_income_actual ///
    "Log gross hourly wage (based on actual working hours)"

// -----------------------------------------------------------------------------
**# 3.3 Demographic, household and employment covariates
// -----------------------------------------------------------------------------

gen interviewd=ym(interview_year, interview_month)
format interviewd %tm

* Gender.

gen female = .
replace female = 0 if t700001 == 1
replace female = 1 if t700001 == 2
label variable female "Female"
label define femalelb 0 "Male" 1 "Female"
label values female femalelb

tab female

* Birth cohorts.
drop cohort
recode t70000y (1944/1950=4 "1944/50") (1951/1960=3 "1951/60") (1961/1970=2 "1961/70") (1971/1980=1 "1971/80") (1981/1989=0 "1981/89"), gen(cohort)

* Interview dates and intervals between waves.
neps: merge 1:1 ID_t wave using "CohortProfile", keep(master match) keepusing(tx8601m tx8601y) nogen
rename tx8601m tx8600m
rename tx8601y tx8600y

gen interview = ym(tx8600y, tx8600m)
label variable interview "Interview date"

bysort ID_t (wave): gen inty_n = tx8600y[_n+1] if _n != _N
bysort ID_t (wave): gen intm_n = tx8600m[_n+1] if _n != _N
gen next_interview = ym(inty_n, intm_n)
label variable next_interview "Next interview date"
drop inty_n intm_n

bysort ID_t (wave): gen inty_n = tx8600y[_n-1] if _n != _N
bysort ID_t (wave): gen intm_n = tx8600m[_n-1] if _n != _N
gen last_interview = ym(inty_n, intm_n)
label variable last_interview "Previous interview date"
drop inty_n intm_n

bysort ID_t (wave): gen next_wave = wave[_n+1] if _n != _N
label variable next_wave "Next wave"
label values next_wave de1871ext1

bysort ID_t (wave): gen last_wave = wave[_n-1] if _n != 1
bysort ID_t (wave): replace last_wave = 0 if _n == 1

format interview next_interview last_interview %tmMonCCYY

gen diff = next_interview - interview
label variable diff "Months between interviews"
replace diff = 0 if mi(diff)

drop tx8600m tx8600y next_interview last_interview next_wave last_wave

* Contact attempts.
neps: merge 1:1 ID_t wave using "Methods", keep(master match) keepusing(tx80200) nogen
rename tx80200 contact_attempts

* Migration background.
gen migration = .
replace migration = 0 if tx29005 == 1 & tx29505 == 1 & tx29705 == 1 & tx29004 == 1
replace migration = 1 if tx29004 == 2 | tx29005 == 2
replace migration = 1 if tx29005 == 1 & tx29004 == 1 & (tx29505 == 2 | tx29705 == 2)
label variable migration "Migration background"
label define migrationlbl 0 "No migration background" 1 "Migration background"
label values migration migrationlbl

* Number of children under 14 and household size.
rename tx20002 childhh2_number
recode childhh2_number (3/10 = 3 "3 or more"), gen(childhh14_number)
drop childhh2_number

recode t741001 (5/55 = 5 "5 or more") (-98 -97 .b .c = .), gen(hhsize)
drop t741001

* Establishment size.
gen firm_size = .
replace firm_size = 1 if inlist(establishment_size, 1, 2)
replace firm_size = 2 if inlist(establishment_size, 3, 4)
replace firm_size = 3 if inlist(establishment_size, 5, 6, 7)
replace firm_size = 4 if establishment_size >= 8 & establishment_size <= 11
label var firm_size "Firm size"
label define firmsizelbl 1 "Micro (<10 empl.)" 2 "Small (10-49 empl.)" 3 "Medium (50-249 empl.)" 4 "Large (250+ empl.)"
label values firm_size firmsizelbl

* Leadership position.
destring ts23212, replace
recode ts23212 (2 = 0 "No") (1 = 1 "Yes") (-98 -97 = .), gen(leadership)
drop ts23212

* Training support index.
gen support_index = ts23229+ts23230+ts23231+ts23232

* Public sector.
rename ts23241 public_sector
recode public_sector (2 = 0) (-97=.)

// -----------------------------------------------------------------------------
**# 3.4 Occupational segments
// -----------------------------------------------------------------------------

xtset ID_t wave

mvdecode ts23201_g2, mv(-55 -98 -97 -95)

* Derive occupation codes at different KldB 2010 levels.
gen strkldb2010 = string(ts23201_g2)
replace strkldb2010 = "0" + strkldb2010 if strlen(strkldb2010) == 4

foreach num of numlist 1 2 3 4 5 {
    gen strkldb2010_`num' = substr(strkldb2010,1,`num')
    gen kldb2010_`num' = real(strkldb2010_`num')
}
gen strkldb2010_last = substr(strkldb2010,5,5)
gen kldb2010_last = real(strkldb2010_last)
recode kldb2010_last (9=.)

drop strkldb2010*

label values kldb2010_3 KLDB3
label variable kldb2010_3 "KldB10 3-digit"

label values kldb2010_2 KLDB2
label variable kldb2010_2 "KldB10 2-digit"

label values kldb2010_1 KLDB1
label variable kldb2010_1 "KldB10 1-digit"

* Define occupational subsegments (S11-S53).
* Agriculture, forestry and horticulture.
recode kldb2010_2 (11 12=11) (else=.), gen(S11)
label variable S11 "Agriculture, forestry/horticulture occ."

* Manufacturing.
recode kldb2010_2 (21 22 23 24 28 93=12) (else=.), gen(S12)
label variable S12 "Manufacturing occ."

* Production technology.
recode kldb2010_2 (25 26 27=13) (else=.), gen(S13)
label variable S13 "Production technology occ."

* Construction.
recode kldb2010_2 (31 32 33 34=14) (else=.), gen(S14)
label variable S14 "Construction/interior occupations"

* Food and hospitality.
recode kldb2010_2 (29 63=21) (else=.), gen(S21)
label variable S21 "Food industry/gastronomy occ."

* Health.
recode kldb2010_2 (81 82=22) (else=.), gen(S22)
label variable S22 "Medical/non-medical health care occ."

* Social and cultural services.
recode kldb2010_2 (83 84 91 94=23) (else=.), gen(S23)
label variable S23 "Social/cultural service occ."

* Commerce and trade.
recode kldb2010_2 (61 62=31) (else=.), gen(S31)
label variable S31 "Commerce/trade occ."

* Management and organisation.
recode kldb2010_2 (71=32) (else=.), gen(S32)
label variable S32 "Business management/organisation occ."

* Business services.
recode kldb2010_2 (72 73 92=33) (else=.), gen(S33)
label variable S33 "Business-related service occ."

* IT and natural science services.
recode kldb2010_2 (41 42 43=41) (else=.), gen(S41)
label variable S41 "IT/natural science service occ."

* Safety and security.
recode kldb2010_2 (53=51) (1=51) (else=.), gen(S51)
label variable S51 "Safety/security occ."

* Transport and logistics.
recode kldb2010_2 (51 52=52) (else=.), gen(S52)
label variable S52 "Traffic/logistics occ."

* Cleaning.
recode kldb2010_2 (54=53) (else=.), gen(S53)
label variable S53 "Cleaning service occ."

* Define major occupational segments (S1-S5).
gen S1 = .
replace S1 = 11 if inlist(S11,11)
replace S1 = 12 if inlist(S12,12)
replace S1 = 13 if inlist(S13,13)
replace S1 = 14 if inlist(S14,14)
label define S_1 11 "Agriculture, forestry/horticulture" ///
                  12 "Manufacturing" 13 "Production technology" 14 "Construction"
label values S1 S_1
label variable S1 "Production occupations"

gen S2 = .
replace S2 = 21 if inlist(S21,21)
replace S2 = 22 if inlist(S22,22)
replace S2 = 23 if inlist(S23,23)
label define S2 21 "Food industry/gastronomy" ///
                 22 "Medical/non-medical health care" 23 "Social/cultural services"
label values S2 S2
label variable S2 "Personal service occupations"

gen S3 = .
replace S3 = 31 if inlist(S31,31)
replace S3 = 32 if inlist(S32,32)
replace S3 = 33 if inlist(S33,33)
label define S3 31 "Commerce/trade" ///
                 32 "Business management" 33 "Business-related services"
label values S3 S3
label variable S3 "Business service occupations"

gen S4 = .
replace S4 = 41 if inlist(S41,41)
label define S4 41 "IT/natural science services"
label values S4 S4
label variable S4 "IT/natural science occupations"

gen S5 = .
replace S5 = 51 if inlist(S51,51)
replace S5 = 52 if inlist(S52,52)
replace S5 = 53 if inlist(S53,53)
label define S5 51 "Security" 52 "Transport/logistics" 53 "Cleaning"
label values S5 S5
label variable S5 "Other economic service occupations"

* Combine occupational segments into a single variable.
gen occseg_orig = .
foreach s in 11 12 13 14 21 22 23 31 32 33 41 51 52 53 {
    replace occseg_orig = `s' if S1 == `s' | S2 == `s' | S3 == `s' | S4 == `s' | S5 == `s'
}

label define Seg ///
11 "Agriculture, forestry/horticulture" ///
12 "Manufacturing occ." ///
13 "Production technology occ." ///
14 "Building/interior construction occ." ///
21 "Food industry/gastronomy/tourism occ." ///
22 "Medical/non-medical health care occ." ///
23 "Social/cultural service occ." ///
31 "Commerce/trade occ." ///
32 "Business management/organisation occ." ///
33 "Business related service occ." ///
41 "IT/natural science service occ." ///
51 "Safety and security occupations" ///
52 "Traffic/logistics occ." ///
53 "Cleaning service occ."
label values occseg_orig Seg
label variable occseg_orig "Occupational segments"

recode occseg_orig (13=0) (11=1) (12=1) (14=1) (22=2) (23=3) (32=4) (33=5) (41=6) (21 31 51 53=7) (52=8), gen(occseg)
#delimit ;
label define f100_kldb2010_segment09lab
0  "Manufacturing occupations"
1  "Other production occupations"
2  "Health occupations"
3  "Social & cultural service occupations"
4  "Management & organisational occupations"
5  "Business services occupations"
6  "IT & science-related service occupations"
7  "Sales & other service occupations"
8  "Traffic/logistics occupations";
#delimit cr
label val occseg f100_kldb2010_segment09lab

drop S11 S12 S13 S14 S21 S22 S23 S31 S32 S33 S41 S51 S52 S53 S1 S2 S3 S4 S5

// -----------------------------------------------------------------------------
**# 3.5 Employment transitions
// -----------------------------------------------------------------------------

* Calculate time to the next interview.
capture drop diff
bysort ID_t (wave): gen next_interviewd = interviewd[_n+1]
gen diff = next_interviewd - interviewd
drop next_interviewd
label variable diff "Difference to next interview date (months)"

* Identify employees and exclude overlapping training spells.
capture drop emptag
gen emptag = splink_emp != .
drop if emptag == 1 & sptype < 26   // Drop overlapping training spells

xtset ID_t wave

gen lag_emptag = l.emptag

sort ID_t wave

// -----------------------------------------------------------------------------
**# 3.6 Keep analysis variables and derive lags
// -----------------------------------------------------------------------------

keep ID_t wave splink cohort analytical_sample ///
    monthly_hours_actual hourly_income_actual log_hourly_income_actual ///
    public_sector hhsize tenure emp_exp yrsedu ///
    fixed_term occseg leadership hhinc overtime ///
    firm_size female age childhh14_number ///
    support_index sptype splink_emp migration

* Construct transformed covariates.
gen log_hhinc = ln(hhinc + 1)
gen tenure_sq = tenure^2
gen emp_exp_sq = emp_exp^2
gen emptag = splink_emp != .

* Lag covariates by one wave.

xtset ID_t wave

foreach var of varlist ///
    log_hourly_income_actual hourly_income_actual public_sector occseg ///
    firm_size yrsedu fixed_term leadership monthly_hours_actual ///
    childhh14_number hhsize overtime tenure tenure_sq emp_exp emp_exp_sq ///
    support_index log_hhinc hhinc {
    gen l`var' = l.`var'
    copydesc `var' l`var'
}

* The unlagged child count and leadership status are needed only to construct lags.
drop childhh14_number leadership

* Save the full person-wave dataset, including preliminary eligibility.
save "$DATANEU/master_total.dta", replace // 126,628 observations

// -----------------------------------------------------------------------------
**# 4. Select the final analytical sample
// -----------------------------------------------------------------------------

use "$DATANEU/master_total.dta", clear   // 126,628 observations

keep if analytical_sample == 1

egen miss = rowmiss( ///
    log_hourly_income_actual female age wave cohort lleadership ///
    lmonthly_hours_actual lfixed_term lpublic_sector loccseg ltenure ///
    lemp_exp lyrsedu lhhsize lchildhh14_number lovertime ///
)

drop if miss != 0
drop miss

* Retain respondents with within-person wage variation.

bys ID_t: egen sd_wage = sd(log_hourly_income_actual)

gen wage_varies = sd_wage > 0 if !missing(sd_wage)

label define wage_varies_lbl 0 "No within-person variation" 1 "Within-person variation"
label values wage_varies wage_varies_lbl
label var wage_varies "Indicator: log hourly income varies over time"

keep if wage_varies == 1

drop sd_wage wage_varies

* Keep observations belonging to consecutive panel pairs.

bysort ID_t (wave): gen n_total = _N
keep if n_total > 1

gen lag_wave = wave - wave[_n-1]
replace lag_wave = . if ID_t != ID_t[_n-1]

gen cons_pair = 0
gen cons_pair_lag = 0
replace cons_pair = 1 if lag_wave == 1
replace cons_pair_lag = 1 if F.lag_wave == 1

gen cons_flag = cons_pair + cons_pair_lag
keep if cons_flag > 0

drop n_total lag_wave cons_pair cons_pair_lag cons_flag

* Retain only the variables required for the descriptive and regression analyses.
keep ID_t wave female age hourly_income_actual log_hourly_income_actual ///
    ltenure lemp_exp lyrsedu lmonthly_hours_actual lfixed_term lpublic_sector ///
    loccseg lhhsize lchildhh14_number lovertime lleadership

save "$DATANEU/master_sample.dta", replace  // 40,596 observations

* Inspect the final sample.
use "$DATANEU/master_sample.dta", clear	// 40,596 observations

xtset ID_t wave
xtdesc
fre wave
xttab female
