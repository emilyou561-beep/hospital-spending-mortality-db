-- Analysis queries for the Hospital_project database
-- measure_id = 1                  : hospital-wide mortality rate (Hybrid_HWM)
-- spending_category_id = 10       : inpatient spending during the index hospital stay
-- spending_category_id = 19       : skilled nursing facility spending, 1-30 days after discharge
-- spending_category_id 15 to 21   : the 7 service types, 1-30 days after discharge

-- Q1. Which 10 hospitals have the lowest hospital-wide mortality rate?
select h.name, h.state_code, hm.score as mortality_rate
from hospital_measures hm
join hospitals h on h.id = hm.hospital_id
join measures m on m.id = hm.measure_id
where m.measure_code = 'Hybrid_HWM'
and hm.score is not null
order by hm.score asc, h.name asc
limit 10;

-- Q2. Which states spend the most on skilled nursing facility care after discharge?
--     (states with at least 20 hospitals)
select h.state_code, count(*) as hospital_count, round(avg(hs.avg_spending), 0) as avg_snf_spending
from hospital_spending hs
join hospitals h on h.id = hs.hospital_id
where hs.spending_category_id = 19
group by h.state_code
having count(*) >= 20
order by avg_snf_spending desc
limit 5;

-- Q3. In Michigan, how does spending after discharge compare with the national average?
select sc.claim_type, round(avg(hs.avg_spending), 0) as michigan_avg, sc.national_avg_spending
from hospital_spending hs
join hospitals h on h.id = hs.hospital_id
join spending_categories sc on sc.id = hs.spending_category_id
where h.state_code = 'MI'
and hs.spending_category_id between 15 and 21
group by sc.claim_type, sc.national_avg_spending
order by michigan_avg desc;

-- Q4. Which ownership types have a higher average mortality rate than the national average?
select o.name as ownership_type, count(hm.score) as hospital_count, round(avg(hm.score), 2) as avg_mortality
from hospital_measures hm
join hospitals h on h.id = hm.hospital_id
join ownership_types o on o.id = h.ownership_type_id
where hm.measure_id = 1
group by o.name
having avg(hm.score) > (select avg(score) from hospital_measures where measure_id = 1)
order by avg_mortality desc;

-- Q5. How does mortality differ among large urban, other urban, and rural hospitals?
select h.urban_rural, count(hm.score) as hospital_count, round(avg(hm.score), 2) as avg_mortality
from hospital_measures hm
join hospitals h on h.id = hm.hospital_id
where hm.measure_id = 1
and h.urban_rural is not null
group by h.urban_rural
order by avg_mortality desc;

-- Q6. Do hospitals with above-average inpatient spending during the stay have lower mortality?
--     Run once with ">" (above average) and once with "<=" (at or below average).
select count(hm.score) as hospital_count, round(avg(hm.score), 2) as avg_mortality
from hospital_spending hs
join hospital_measures hm on hm.hospital_id = hs.hospital_id
where hs.spending_category_id = 10
and hm.measure_id = 1
and hs.avg_spending > (select avg(avg_spending) from hospital_spending where spending_category_id = 10);
