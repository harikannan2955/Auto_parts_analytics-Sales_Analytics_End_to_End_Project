create or replace view vw_customer_segments as
with latest_data as(
	select max(order_date)::date as business_last_order
	from sales_orders so 
),customer_data as(
select 
	so.customer_id ,
	max(so.order_date)::date as customer_last_order,
	count(*) as frequency,
	sum(so.total_amount ) as monetary
from 
	sales_orders so
where 
	so.customer_id is not null
group by 
	so.customer_id
), rfm_values as(
select
	cd.customer_id,
	ld.business_last_order - cd.customer_last_order as recency,
	cd.frequency, 
	cd.monetary 
from customer_data cd
cross join latest_data ld
),rfm_scores as(
select *,
	ntile(5) over(order by recency desc) as rscore,
	ntile(5) over(order by frequency asc) as fscore,
	ntile(5) over(order by monetary asc) as mscore,
	ntile(10) over(order by monetary asc) as decile_value
from rfm_values 
)
select  
	customer_id,
	rscore + fscore + mscore as rfm_score,
	case 
		when rscore = 5 and fscore = 5 and mscore = 5 then 'Champion'
		when rscore >=4 and fscore >=3 then 'Loyal'
		when rscore >=2 and fscore <=2 then 'Risk'
		when rscore = 1 and fscore =1 then 'Lost'
		else 'Intermediate'
	end as RFM_Segment
from 
	rfm_scores
where decile_value = 10
order by 
	rfm_score desc
	
select * from vw_customer_segments vcs 
