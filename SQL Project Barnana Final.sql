use ipl;

-- Q1)	List the different types of columns in table “ball_by_ball” (using information schema)
DESCRIBE ball_by_ball;

-- Q2)	What is the total number of runs scored in 1st season by RCB 
Select sum(b.Runs_Scored + coalesce(e.Extra_Runs, 0)) AS Total_Runs
from ball_by_ball b
join matches m on b.Match_Id = m.Match_Id
join team t on b.Team_Batting = t.Team_Id
left join extra_runs e ON b.Match_Id = e.Match_Id 
 and b.Over_Id = e.Over_Id 
 and b.Ball_Id = e.Ball_Id 
 and b.Innings_No = e.Innings_No
where m.Season_Id = 6
and t.Team_Name = "Royal Challengers Bangalore";

-- Q3)	How many players were more than the age of 25 during season 2014?
select count(distinct pm.Player_id ) as Older_Than_25
from  Matches m 
join Player_Match pm on m.Match_ID = pm.Match_ID
join Player p on pm.Player_Id = p.Player_Id
where m.Season_Id = 7
and timestampdiff(Year, p.DOB, m.Match_Date) > 25;

-- Q4)	How many matches did RCB win in 2013? 
select count(*) As Total_rcb_win
from Matches m 
join Season s on m.Season_Id = s.Season_Id
where s.Season_Id = 6 and m.Match_Winner = 2;

-- Q5)	List the top 10 players according to their strike rate in the last 4 seasons
Select p.Player_Name, sum(b1.Runs_Scored) as Total_Run, count(*) as Balls_Faced,
    round(sum(b1.Runs_Scored) * 100.0 / count(*), 2) as Strike_Rate
from ball_by_ball b1
join matches m on b1.Match_Id = m.Match_Id
join season s on m.Season_Id = s.Season_Id
join player p on b1.Striker = p.Player_Id
where s.Season_Year >= (select max(Season_Year) - 3 from season)
group by p.Player_Name
order by Strike_Rate desc limit 10;

-- Q6)	What are the average runs scored by each batsman considering all the seasons?

with player_runs as (select striker as player_id, sum(runs_scored) as total_runs
from ball_by_ball
group by striker),
player_innings as (select striker as player_id, count(distinct concat(match_id, '-', innings_no)) as innings_played
from ball_by_ball
group by striker)
select p.player_name, r.total_runs, i.innings_played, round(r.total_runs * 1.0 / i.innings_played, 2) as avg_runs
from player_runs r
join player_innings i on r.player_id = i.player_id
join player p on p.player_id = r.player_id
order by avg_runs desc;


-- Q7)	What are the average wickets taken by each bowler considering all the seasons?
select p.Player_Name, s.Season_Year,
    count(distinct concat(wt.Match_Id, '-', wt.Over_Id, '-', wt.Ball_Id)) as Total_Wickets,
    count(distinct b.Match_Id) as Matches_Played,
    round(count(distinct concat(wt.Match_Id, '-', wt.Over_Id, '-', wt.Ball_Id)) / count(distinct b.Match_Id), 2) as Avg_Wickets_Per_Match
from ball_by_ball b
join wicket_taken wt on b.Match_Id = wt.Match_Id 
    and b.Over_Id = wt.Over_Id 
    and b.Ball_Id = wt.Ball_Id
join matches m on b.Match_Id = m.Match_Id
join season s on m.Season_Id = s.Season_Id
join player p on b.Bowler = p.Player_Id
where wt.Kind_Out is not null
group by p.Player_Name, s.Season_Year
order by p.Player_Name, s.Season_Year;


-- Q8) List all the players who have average runs scored greater than the overall average and who have taken wickets greater than the overall average

with Player_wise_runs_avg as (select bb.Striker, Avg(Runs_Scored) as PlayerAvg
from ball_by_ball bb
join wicket_taken wt on bb.Match_Id = wt.Match_Id and  bb.Innings_No = wt.Innings_No and bb.Over_Id = wt.Over_Id and bb.Ball_Id = wt.Ball_Id
group by bb.Striker
order by bb.Striker),

Player_wise_wicket_taken as (select bb.Bowler, Count(*) as perBowlerWicketTaken
from ball_by_ball bb
join wicket_taken wt on bb.Match_Id = wt.Match_Id and  bb.Innings_No = wt.Innings_No and bb.Over_Id = wt.Over_Id and bb.Ball_Id = wt.Ball_Id
group by bb.Bowler
order by bb.Bowler),

overal as (select avg(Runs_Scored) Total_avg, avg(pt.perBowlerWicketTaken) total_bollwing_avg
from ball_by_ball bb
join wicket_taken wt on bb.Match_Id = wt.Match_Id and  bb.Innings_No = wt.Innings_No and bb.Over_Id = wt.Over_Id and bb.Ball_Id = wt.Ball_Id
join Player_wise_wicket_taken pt)

select pa.Striker
from  Player_wise_runs_avg pa
join Player_wise_wicket_taken pt on pa.Striker = pt.Bowler
join overal o
where PlayerAvg > Total_avg and perBowlerWicketTaken > total_bollwing_avg
order by pa.striker;

-- Q9) Create a table rcb_record table that shows the wins and losses of RCB in an individual venue.

create table rcb_record as
select v.Venue_Id, sum(case when m.Match_winner = 2 then 1 ELSE 0 End) as Wins,
                   sum(case when m.Match_winner != 2 and (m.Team_1 = 2 or m.Team_2 = 2) then 1 ELSE 0 End) as Losses
from matches m
join venue v on m.Venue_id = v.Venue_id
where m.Team_1 = 2 or m.Team_2 = 2
group by v.Venue_Id;

-- Q10) What is the impact of bowling style on wickets taken?

select bs.Bowling_skill, count(wt.Player_Out) as Wicket_taken
from ball_by_ball as bb
join wicket_taken as wt on bb.Match_Id = wt.Match_Id 
           and  bb.Innings_No = wt.Innings_No 
		   and bb.Over_Id = wt.Over_Id and bb.Ball_Id = wt.Ball_Id
join player as p on bb.Bowler = p.Player_Id
join bowling_style as bs on p.Bowling_skill = bs.Bowling_Id
group by bs.Bowling_skill;

-- Q11) Write the SQL query to provide a status of whether the performance of the team is better than the previous year's 
-- performance on the basis of the number of runs scored by the team in the season and the number of wickets taken 

with team_runs as (select m.Season_Id, b.Team_Batting AS Team_Id, sum(b.Runs_Scored) as Total_Runs
from Ball_by_Ball b
join Matches m on b.Match_Id = m.Match_Id
group by m.Season_Id, b.Team_Batting),

team_wickets as (select m.Season_Id, b.Team_Bowling AS Team_Id, count(w.Player_Out) as Total_Wickets
from Ball_by_Ball b
join Matches m ON b.Match_Id = m.Match_Id
join Wicket_Taken w on b.Match_Id = w.Match_Id
and b.Over_Id = w.Over_Id
and b.Ball_Id = w.Ball_Id
and b.Innings_No = w.Innings_No
group by m.Season_Id, b.Team_Bowling),

combined as (select r.Season_Id, r.Team_Id, r.Total_Runs, w.Total_Wickets
from team_runs r
join team_wickets w on r.Season_Id = w.Season_Id and r.Team_Id = w.Team_Id),

with_previous as (
select c.*, s.Season_Year, lag(c.Total_Runs) over (partition by c.Team_Id order by s.Season_Year) as Prev_Total_Runs,
                           lag(c.Total_Wickets) over (partition by c.Team_Id order by s.Season_Year) as Prev_Total_Wickets
from combined c
join Season s on c.Season_Id = s.Season_Id)

select t.Team_Name, wp.Season_Year, wp.Total_Runs, wp.Total_Wickets, wp.Prev_Total_Runs, wp.Prev_Total_Wickets,
   CASE
    when wp.Total_Runs > wp.Prev_Total_Runs and wp.Total_Wickets > wp.Prev_Total_Wickets then 'Improved'
    when wp.Total_Runs < wp.Prev_Total_Runs and wp.Total_Wickets < wp.Prev_Total_Wickets then 'Declined'
	else 'Same'
    end as Performance_Status
from with_previous wp
join Team t on wp.Team_Id = t.Team_Id
where wp.Prev_Total_Runs is not null and wp.Prev_Total_Wickets is not null
order by t.Team_Name, wp.Season_Year;


-- Q13) Using SQL, write a query to find out the average wickets taken by each bowler in each venue. 
-- Also, rank the gender according to the average value.

with Bowler_Avg_Wickets as (select p.Player_Id, p.Player_Name, v.Venue_Name,
        count(wt.Player_Out) / count(distinct m.Match_Id) as Avg_Wickets
    from ball_by_ball bb
    join wicket_taken wt on bb.Match_Id = wt.Match_Id 
        and bb.Innings_No = wt.Innings_No 
        and bb.Over_Id = wt.Over_Id 
        and bb.Ball_Id = wt.Ball_Id
    join player p on bb.Bowler = p.Player_Id
    join matches m on bb.Match_Id = m.Match_Id
    join venue v on m.Venue_Id = v.Venue_Id
    group by p.Player_Id, p.Player_Name, v.Venue_Name)
select Player_Id, Player_Name, Venue_Name, Avg_Wickets,
    row_number() over (order by Avg_Wickets desc) as Wicket_Rank
from Bowler_Avg_Wickets
order by Wicket_Rank;


-- Q14)	Which of the given players have consistently performed well in past seasons? (will you use any visualization to solve the problem)

WITH Batting as (select p.Player_Id, p.Player_Name, s.Season_Year, sum(b.Runs_Scored) as Total_Runs
from Ball_by_Ball b
join Matches m on b.Match_Id = m.Match_Id
join Season s on m.Season_Id = s.Season_Id
join Player p on b.Striker = p.Player_Id
group by p.Player_Id, p.Player_Name, s.Season_Year
order by p.Player_Name, s.Season_Year),

Bowling as (select p.Player_Id, p.Player_Name, s.Season_Year, count(w.Player_Out) as Total_Wickets
from Ball_by_Ball b
join Wicket_Taken w on b.Match_Id = w.Match_Id
and b.Over_Id = w.Over_Id
and b.Ball_Id = w.Ball_Id
and b.Innings_No = w.Innings_No
join Matches m on b.Match_Id = m.Match_Id
join Season s on m.Season_Id = s.Season_Id
join Player p on b.Bowler = p.Player_Id
group by p.Player_Id, p.Player_Name, s.Season_Year
order by p.Player_Name, s.Season_Year)

select b.Player_Id, b.Player_Name, count(distinct b.Season_Year) as best_seasons
from (select Player_Id, Player_Name, Season_Year from Batting where Total_Runs > 400
      UNION ALL
      select Player_Id, Player_Name, Season_Year from Bowling where Total_Wickets > 15) b
group by b.Player_Id, b.Player_Name
having count(distinct b.Season_Year) >= 3
order by best_seasons desc;


-- Q15) Are there players whose performance is more suited to specific venues or conditions? (how would you present this using charts?) 

select p.Player_Name, v.Venue_Name, sum(b1.Runs_Scored) as Total_Runs, count(*) as Balls_Faced,
    round(sum(b1.Runs_Scored) * 1.0 / COUNT(*), 2) as Strike_Rate
from ball_by_ball b1
join matches m on b1.Match_Id = m.Match_Id
join venue v on m.Venue_Id = v.Venue_Id
join player p on b1.Striker = p.Player_Id
group by p.Player_Name, v.Venue_Name
order by p.Player_Name, Total_Runs desc;

use ipl;
												-- Subjective Questions--
                                                
-- Q1) How does the toss decision affect the result of the match? 
-- (which visualizations could be used to present your answer better) And is the impact limited to only specific venues?

select v.Venue_Name, td.Toss_Name as Toss_Decision, count(*) as Total_Matches,
    sum(case when m.Toss_winner = m.Match_winner then 1 else 0 end) as Matches_Won_After_Toss,
    round(sum(case when m.Toss_winner = m.Match_winner then 1 else 0 end) * 100.0 / count(*), 2) as Win_Percentage
from  matches m
join toss_decision td on m.Toss_Decide = td.Toss_Id
join venue v on m.Venue_Id = v.Venue_Id
group by v.Venue_Name, td.Toss_Name
order by v.Venue_Name, Win_Percentage desc;

-- Q2)	Suggest some of the players who would be best fit for the team.

-- Top 10 Batsmen with High Average Runs
select p.Player_Name, round(sum(b.Runs_Scored) * 1.0 / count(distinct m.Match_Id), 2) as Avg_Runs_Per_Match
from ball_by_ball b
join Matches m on b.Match_Id = m.Match_Id
join Player p on b.Striker = p.Player_Id
group by p.Player_Name
having count(distinct m.Match_Id) >= 5  -- filters out players who played very few matches
order by Avg_Runs_Per_Match desc limit 10;

-- Top 10 Bowlers with Total Wickets
select p.Player_Name, count(w.Player_Out) as Total_Wickets
from ball_by_ball b
join Wicket_Taken w on b.Match_Id = w.Match_Id
and b.Over_Id = w.Over_Id
and b.Ball_Id = w.Ball_Id
and b.Innings_No = w.Innings_No
join Player p on b.Bowler = p.Player_Id
group by p.Player_Name
order by Total_Wickets desc limit 10;


-- Q3) What are some of the parameters that should be focused on while selecting the players?

-- For top batsmen
select p.Player_Name, count(*) as Balls_Faced, SUM(b.Runs_Scored) as Total_Runs, round(sum(b.Runs_Scored) * 1.0 / count(*), 2) AS Strike_Rate
from ball_by_ball b
join matches m on b.Match_Id = m.Match_Id
join season s on m.Season_Id = s.Season_Id
join player p on b.Striker = p.Player_Id
where s.Season_Year >= (select max(Season_Year) - 3 from season)
group by p.Player_Name
having count(*) >= 40 -- minimum balls faced
order by Strike_Rate desc, Total_Runs desc limit 10;

-- for top Bowlers
select p.Player_Name, count(*) as Balls_Bowled, count(wt.Player_out) as Wickets, round(count(wt.Player_out) * 1.0 / count(*), 2) AS Wicket_Per_Ball
from ball_by_ball b
join matches m on b.Match_Id = m.Match_Id
join season s on m.Season_Id = s.Season_Id
join player p on b.Bowler = p.Player_Id
left join wicket_taken wt on b.Match_Id = wt.Match_Id 
                    and b.Over_Id = wt.Over_Id 
                    and b.Ball_Id = wt.Ball_Id
where s.Season_Year >= (select max(Season_Year) - 3 from season)
group by p.Player_Name
having count(*) >= 30 -- min overs
order by Wickets desc, Wicket_Per_Ball desc limit 10;


-- Q4)	Which players offer versatility in their skills and can contribute effectively with both bat and ball? (can you visualize the data for the same)

select p.Player_Name, coalesce(batting.Total_Runs, 0) as Total_Runs, coalesce(bowling.Total_Wickets, 0) as Total_Wickets
from Player p
left join (select b.Striker as Player_Id, sum(b.Runs_Scored) as Total_Runs
		   from ball_by_ball b
           group by b.Striker) as batting on p.Player_Id = batting.Player_Id
left join (select b.Bowler as Player_Id, count(w.Player_Out) as Total_Wickets
           from ball_by_ball b
           join Wicket_Taken w on b.Match_Id = w.Match_Id 
                       and b.Over_Id = w.Over_Id 
                       and b.Ball_Id = w.Ball_Id 
                       and b.Innings_No = w.Innings_No
           group by b.Bowler) as bowling on p.Player_Id = bowling.Player_Id
where Total_Runs >= 300 and Total_Wickets >= 15
order by Total_Runs desc, Total_Wickets desc;


 -- Q5) Are there players whose presence positively influences the morale and performance of the team? (justify your answer using visualization)
 
select player_name, count(*) as matches_played, sum(case when team_id = match_winner then 1 else 0 end) as matches_won,
round(sum(case when team_id = match_winner then 1 else 0 end) * 100.0 / count(*), 2) as win_percentage
from (select distinct m.match_id, p.player_name, pb.team_batting as team_id, m.match_winner
	  from ball_by_ball pb
      join matches m on pb.match_id = m.match_id
	  join player p on pb.striker = p.player_id) as player_matches
group by player_name
having matches_played >= 10
order by win_percentage desc limit 10;

-- Q6)	What would you suggest to RCB before going to the mega auction? 
select p.player_name, count(distinct m.match_id) as matches_played,
sum(case when m.match_winner = b.team_batting then 1 else 0 end) as matches_won,
round(sum(case when m.match_winner = b.team_batting then 1 else 0 end) * 100.0 / count(distinct m.match_id), 2) as win_percentage
from ball_by_ball b
join matches m on b.match_id = m.match_id
join player p on b.striker = p.player_id
where b.team_batting = 2
group by p.player_name
having matches_played >= 10
order by win_percentage desc limit 10;


-- Q7) What do you think could be the factors contributing to the high-scoring matches and the impact on viewership and team strategies

select  v.venue_name, round(avg(b.runs_scored), 2) as avg_runs_per_ball,
round(sum(b.runs_scored) * 1.0 / count(distinct m.match_id), 2) as avg_total_per_match
from ball_by_ball b
join matches m on b.match_id = m.match_id
join venue v on m.venue_id = v.venue_id
group by v.venue_name
order by avg_total_per_match desc;

-- Q8)	Analyze the impact of home-ground advantage on team performance and identify strategies to maximize this advantage for RCB.

select t.team_name as team, v.venue_name as home_venue, count(*) as matches_played_at_home,
sum(case when m.match_winner = t.team_id then 1 else 0 end) as wins_at_home,
round(sum(case when m.match_winner = t.team_id then 1 else 0 end) * 100.0 / count(*), 2) as win_percentage_at_home
from matches m
join venue v on m.venue_id = v.venue_id                                        
join team t on m.team_1 = t.team_id or m.team_2 = t.team_id
where v.venue_name like '%chinnaswamy%'
and (m.team_1 = t.team_id or m.team_2 = t.team_id)
group by t.team_name, v.venue_name
order by win_percentage_at_home desc;

-- Q9) Come up with a visual and analytical analysis of the RCB's past season's performance and potential reasons for them not winning a trophy.

-- Win percentage in each season
select s.season_year, count(m.match_id) as matches_played, sum(case when m.match_winner = t.team_id then 1 else 0 end) as matches_won,
round(sum(case when m.match_winner = t.team_id then 1 else 0 end) * 100.0 / count(m.match_id), 2) as win_percentage
from matches m
join season s on m.season_id = s.season_id
join team t on t.team_name = 'Royal Challengers Bangalore'
where m.team_1 = t.team_id or m.team_2 = t.team_id
group by s.season_year
order by s.season_year;

-- Batting consistency (average runs per match)
select p.player_name, round(sum(b.runs_scored) * 1.0 / count(distinct m.match_id), 2) as avg_runs
from ball_by_ball b
join matches m on b.match_id = m.match_id
join player p on b.striker = p.player_id
where b.team_batting = 2
group by p.player_name                                                 
having count(distinct m.match_id) >= 5
order by avg_runs desc;

-- Bowling performance (economy rate)
select p.player_name, round(sum(b.runs_scored) * 6.0 / count(*), 2) as economy_rate
from ball_by_ball b
join player p on b.bowler = p.player_id                                   
where b.bowler in (select distinct b1.bowler
                   from ball_by_ball b1
                   where b1.team_bowling = 2)
group by p.player_name
having count(*) >= 30
order by economy_rate asc;

-- Q11) In the "Match" table, some entries in the "Opponent_Team" column are incorrectly spelled as "Delhi_Capitals" instead of "Delhi_Daredevils". 
-- Write an SQL query to replace all occurrences of "Delhi_Capitals" with "Delhi_Daredevils".

update Matches
set Opponent_Team = 'Delhi_Daredevils'                   
where Opponent_Team = 'Delhi_Capitals';





