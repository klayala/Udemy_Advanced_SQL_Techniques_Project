-- Connect to database
USE maven_advanced_sql;

-- PART I: SCHOOL ANALYSIS

-- TASK 1: View the schools and school details tables
SELECT * FROM schools;
SELECT * FROM school_details;

-- TASK 2: In each decade, how many schools were there that produced players? 
SELECT  10*FLOOR(YEARID/10)  AS decade_start, count(distinct schoolID)
FROM schools
GROUP BY 1;




-- TASK 3: What are the names of the top 5 schools that produced the most players? 
SELECT d.name_full, s.SchoolID, Count(Distinct s.playerID) as totalplayers
FROM schools s
INNER JOIN school_details d on d.schoolID = s.SchoolID
GROUP BY 1,2
ORDER BY totalplayers desc
LIMIT 5;


-- TASK 4: For each decade, what were the names of the top 3 schools that produced the most players? [Window Functions]
with cte as(
SELECT d.name_full, s.schoolID, 10 * FLOOR(s.YEARID / 10)  AS decade_start, count(distinct s.playerID) as totalplayers
FROM schools s
INNER JOIN school_details d on d.SchoolID = s.SchoolID
GROUP BY 1,2,3
ORDER BY decade_start desc, totalplayers desc),
cte2 as(
select *, 
dense_rank() over(partition by decade_start order by totalplayers desc) as rnk
from cte
order by decade_start desc, totalplayers desc)
select * 
from cte2
where rnk < 4;


-- PART II: SALARY ANALYSIS

-- TASK 1: View the salaries table
SELECT * FROM salaries;

-- TASK 2: Return the top 20% of teams in terms of average annual spending 
with cte as (
select teamID, yearID, round(sum(salary),0) as total_salarycost
from salaries
group by 1,2
order by 1,2),
cte2 as(
select teamID, 
AVG(total_salarycost) AS avg_spend,
NTILE(5) OVER (ORDER BY AVG(total_salarycost) DESC) AS spend_pct	
from cte
group by 1)
select teamID, round(avg_spend/1000000, 1) as avg_spendrounded, spend_pct 
from cte2
where spend_pct = 1
order by avg_spendrounded desc;




-- TASK 3: For each team, show the cumulative sum of spending over the years 
with cte as(
select teamID, yearID, sum(salary) as totalsalary
from salaries
group by 1,2
order by 1,2)
select *, sum(totalsalary) over (partition by teamID order by yearID) as cumulative_salary
from cte;


-- TASK 4: Return the first year that each team's cumulative spending surpassed 1 billion [Min / Max Value Filtering]

with cte as(
select teamID, yearID, sum(salary) as totalsalary
from salaries
group by 1,2
order by 1,2),
cte2 as(
select *, sum(totalsalary) over (partition by teamID order by yearID) as cumulative_salary
from cte),
cte3 as (
select * 
from cte2
where cumulative_salary >= 1000000000),
cte4 as(select *, dense_rank() over(partition by teamID order by cumulative_salary asc) as rnk
from cte3)
select * 
from cte4
where rnk = 1;



-- PART III: PLAYER CAREER ANALYSIS

-- TASK 1: View the players table and find the number of players in the table
SELECT * FROM players;
SELECT COUNT(*) FROM players;

-- TASK 2: For each player, calculate their age at their first (debut) game, their last game,
-- and their career length (all in years). Sort from longest career to shortest career. [Datetime Functions]

with cte as (
select distinct nameGiven, birthYear, birthMonth, birthDay, debut, finalGame, cast(concat(birthYear,'-', birthMonth,'-',birthDay) as Date) as playerbday
from players)
select nameGiven, playerbday, debut, finalGame, timestampdiff(YEAR,playerbday, debut) as DebutAge, timestampdiff(YEAR,playerbday, finalGame) as FinalAge,
timestampdiff(YEAR, debut, finalGame) as careerlength
from cte
order by careerlength desc;


-- TASK 3: What team did each player play on for their starting and ending years? [Joins]
with cte as (SELECT  p.nameGiven, p.playerID,p.debut, s.teamID as startingteam, s.yearID as startingyear, p.finalGame, e.teamID as endingTeam, e.yearID as endingYear
FROM players p
INNER JOIN salaries s on s.playerID = p.playerID and YEAR(p.debut) = s.yearID
INNER JOIN salaries e on e.playerID = p.playerID and YEAR(p.finalGame) = e.yearID
Order BY nameGiven)
select playerID, nameGiven, startingteam, startingyear, finalGame, endingTeam, endingYear
from cte 
order by nameGiven asc;



-- TASK 4: How many players started and ended on the same team and also played for over a decade? [Basics]
with cte as (SELECT  p.nameGiven, p.playerID,p.debut, s.teamID as startingteam, s.yearID as startingyear, p.finalGame, e.teamID as endingTeam, e.yearID as endingYear
FROM players p
INNER JOIN salaries s on s.playerID = p.playerID and YEAR(p.debut) = s.yearID
INNER JOIN salaries e on e.playerID = p.playerID and YEAR(p.finalGame) = e.yearID
Order BY nameGiven),
cte2 as (select playerID, nameGiven, startingteam, startingYear, finalGame, endingTeam, endingYear
from cte 
order by nameGiven asc)
Select nameGiven, startingteam, startingyear, finalGame, endingTeam, endingYear, endingYear - startingYear as careerlength
from cte2
where startingteam = endingTeam and endingYear - startingYear > 10;


-- PART IV: PLAYER COMPARISON ANALYSIS

-- TASK 1: View the players table
SELECT * FROM players;

-- TASK 2: Which players have the same birthday? Hint: Look into GROUP_CONCAT / LISTAGG / STRING_AGG [String Functions]

-- solution, note to self: review group_concat
WITH bn AS (SELECT	CAST(CONCAT(birthYear, '-', birthMonth, '-', birthDay) AS DATE) AS birthdate,
					nameGiven
			FROM	players)
            
SELECT	birthdate, GROUP_CONCAT(nameGiven SEPARATOR ', ') AS players
FROM	bn
WHERE	YEAR(birthdate) BETWEEN 1980 AND 1990
GROUP BY birthdate
ORDER BY birthdate;




-- TASK 3: Create a summary table that shows for each team, what percent of players bat right, left and both [Pivoting]
with cte as
(SELECT  s.teamID,
sum(case when bats = 'R' then 1 else 0 end) as rightbat,
sum(case when bats = 'L' then 1 else 0 end) as leftbat,
sum(case when bats = 'B' then 1 else 0 end) as bothbat
from salaries s
Inner Join players p on p.playerID = s.playerID
group by 1)
select *, 
round(rightbat/(leftbat+bothbat+rightbat),1) as rightbatpct,
round(leftbat/(rightbat+bothbat+leftbat),1) as leftbatpct,
round(bothbat/(leftbat+rightbat+bothbat),1) as bothbatpct
from cte;



-- TASK 4: How have average height and weight at debut game changed over the years, and what's the decade-over-decade difference? [Window Functions]

SELECT debut, avg(weight) over(partition by debut order by debut) as avg_weight_debut,
avg(height) over(partition by debut order by debut) as avg_weight_debut
from players
where debut is not null and debut > '1980-01-01';

with cte as(
SELECT 10*floor(year(debut)/10) as decade, 
avg(weight) as avg_weight,
avg(height) as avg_height
from players
where debut is not null
group by 1
order by decade desc)
select *, 
avg_weight - lag(avg_weight, 1) over(order by decade) as weight_diff,
avg_height - lag(avg_height, 1) over(order by decade) as height_diff
from cte



