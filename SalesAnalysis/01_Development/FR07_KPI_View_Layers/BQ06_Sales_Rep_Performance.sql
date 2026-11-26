
create or replace view vw_sales_rep_performance as
with employees_revenue as(
select
	e.employee_id,
	e.first_name || ' ' || e.last_name  as emp_name,
	sum(so.total_amount)as total_revenue
from 
	employees e
join 
	sales_orders so on so.employee_id = e.employee_id and so.order_status = 'Delivered'
group by 
	e.employee_id ,
	emp_name 
),employees_rank as(
select *,
	dense_rank() over(order by total_revenue desc) as rank
from employees_revenue 
)
select * from employees_rank 
where rank<= 10
order by rank, employee_id 

select * from vw_sales_rep_performance vsrp 