select 
job_location as location,
count(*) as postings
from {{ref('job_postings')}}
group by 1
order by 2 desc
limit 10