-- 
/* В данном файле собраны отдельные запросы по каждой исследоумемой метрике\гипотизе. 
 * Многие запросы являются избыточными. Сделано это сознательно, для единообразия + подготовка к использованию данных скриптом в Metabase
 *  
 * https://github.com/antipovdenis/SQL_Metabase_Project.git
 */

/*Можем ли выделить временные когорты?
select date_joined::date, count(*) from users
where company_id = 1
group by 1
order by 1
-- нет, ибо студенты регистрировались на протяжении всего периода работы с платформой в индивидуально порядке*/

/* исключаем ли неактивированных польльзвателей*/
SELECT * FROM codesubmit
JOIN users
ON users.id = codesubmit.user_id
WHERE company_id = 1 AND user_id>93 AND is_active = 0
-- запрос показал, что пользователи с неактивным статусом решали задачи, значит не исключаем их

-- сколько всего пользователей клиента 1, исключаем тестовых пользователей с  id < 94
SELECT * 
FROM users
WHERE company_id = 1
	  AND id >93

-- захоидил хотя бы раз на платформу  123
 WITH users_corp AS (
SELECT id AS user_id, username
FROM users 
WHERE company_id =1 AND users.id > 93
)
SELECT count(DISTINCT user_id) exists_one_entry
FROM userentry 
WHERE user_id IN (SELECT user_id FROM users_corp) 
ORDER BY 1

-- сколько пытались решить хотя бы одну задачу  96
WITH users_corp AS (
SELECT id AS user_id
FROM users 
WHERE company_id =1 AND users.id > 93
),
all_attempts AS ( 
 SELECT user_id, created_at, problem_id 
 FROM coderun 
 WHERE user_id IN (SELECT * FROM users_corp)
UNION ALL 
 SELECT user_id, created_at, problem_id 
 FROM codesubmit 
 WHERE user_id IN (SELECT * FROM users_corp)
 )
 SELECT count(DISTINCT user_id) FROM all_attempts 
 
-- динамика заходов на платфру по дням
 WITH users_corp AS (
SELECT id AS user_id
FROM users 
WHERE company_id =1 AND users.id > 93
)
SELECT entry_at::DATE, count(*) student_cnt 
FROM userentry
WHERE user_id IN (SELECT user_id FROM users_corp) 
GROUP BY 1
ORDER BY 1

-- динамика создания учеток по месяцам
WITH users_corp AS (
SELECT id AS user_id
FROM users 
WHERE company_id =1 AND users.id > 93
)
SELECT EXTRACT(YEAR FROM date_joined), EXTRACT(MONTH FROM date_joined), count(*)
FROM users
WHERE id IN (SELECT user_id FROM users_corp)
GROUP BY 1,2
ORDER BY 1,2

-- динамика попыток решить задач и решенных задач по дням
WITH users_corp AS (
SELECT id AS user_id
FROM users 
WHERE company_id =1 AND users.id > 93
),
tasks_submit as (
SELECT  created_at::Date AS date_active, 
        count(CASE WHEN is_false=0 THEN problem_id END) task_resolted,
        count(*) task_submit
FROM codesubmit 
JOIN users_corp USING(user_id)
GROUP BY 1 
ORDER BY 1 DESC
) 
SELECT  date_active, 
        task_submit, 
        task_resolted
FROM tasks_submit

-- динамика заходов студентов на платформу
WITH users_corp AS (
SELECT id AS user_id, username
FROM users 
WHERE company_id = 1 AND users.id > 93 
)
SELECT  EXTRACT(YEAR FROM entry_at),
		EXTRACT(MONTH FROM entry_at), 
		count(*) student_cnt 
FROM userentry
GROUP BY 1,2
ORDER BY 1,2

-- кто ничего не делал на платформе вообще
SELECT u.id
FROM users u
LEFT JOIN coderun cr ON cr.user_id = u.id 
LEFT JOIN codesubmit cs ON cs.user_id = u.id 
LEFT JOIN teststart t ON t.user_id = u.id 
WHERE u.company_id = 1 AND u.id >93 AND cr.id IS NULL AND cs.id IS NULL AND t.id IS NULL 

-- соотношение задач (публичные, домашние)
WITH tasks_corp AS (
(SELECT	problem.id AS problem_id,
		0 AS homework,
		Language.name AS LANGUAGE
FROM problem
LEFT JOIN languagetoproblem 
ON languagetoproblem.pr_id = problem.id
JOIN Language 
ON Language.id = languagetoproblem.lang_id 
WHERE problem.is_visible = TRUE
	  AND problem.is_private = FALSE)
UNION ALL 
(SELECT problem.id AS problem_id, 
		1 AS homework,
		Language.name AS LANGUAGE
FROM problem_to_company
JOIN problem
ON problem_to_company.problem_id = problem.id
JOIN languagetoproblem 
ON languagetoproblem.pr_id = problem.id
JOIN Language 
ON Language.id = languagetoproblem.lang_id 
WHERE problem_to_company.company_id = 1
	  AND problem.is_visible = TRUE)
)
SELECT  'Домашние' task_type,
		 sum(homework) as total
FROM tasks_corp
UNION ALL 
SELECT  'Публичные' task_type,
        sum(CASE WHEN homework = 0 THEN 1 ELSE 0 END) common_task_total
FROM tasks_corp

-- решенных домашних и публичных
WITH users_corp AS (
SELECT id AS user_id, username
FROM users 
WHERE company_id = 1 AND users.id > 93 
),
tasks_corp AS (
-- все задачи для клиента 1 с пометкой языка, домаш.задания, сложности и рейтинга
(SELECT	problem.id AS problem_id,
		0 AS homework,
		Language.name AS LANGUAGE
FROM problem
LEFT JOIN languagetoproblem 
ON languagetoproblem.pr_id = problem.id
JOIN Language 
ON Language.id = languagetoproblem.lang_id 
WHERE problem.is_visible = TRUE
	  AND problem.is_private = FALSE)
UNION ALL 
(SELECT problem.id AS problem_id, 
		1 AS homework,
		Language.name AS LANGUAGE
FROM problem_to_company
JOIN problem
ON problem_to_company.problem_id = problem.id
JOIN languagetoproblem 
ON languagetoproblem.pr_id = problem.id
JOIN Language 
ON Language.id = languagetoproblem.lang_id 
WHERE problem_to_company.company_id = 1
	  AND problem.is_visible = TRUE)
),
all_solved_task AS
(SELECT DISTINCT user_id, problem_id, homework
FROM codesubmit
JOIN tasks_corp USING(problem_id)
JOIN users_corp USING(user_id)
WHERE is_false = 0
)
SELECT  count(CASE WHEN homework = 0 THEN 1 END),
		count(CASE WHEN homework = 1 THEN 1 END)
FROM all_solved_task


-- решенных на разных языках
WITH users_corp AS (
SELECT id AS user_id, username
FROM users 
WHERE company_id = 1 AND users.id > 93 
),
tasks_corp AS (
-- все задачи для клиента 1 с пометкой языка, домаш.задания, сложности и рейтинга
(SELECT	problem.id AS problem_id,
		0 AS homework,
		Language.name AS LANGUAGE
FROM problem
LEFT JOIN languagetoproblem 
ON languagetoproblem.pr_id = problem.id
JOIN Language 
ON Language.id = languagetoproblem.lang_id 
WHERE problem.is_visible = TRUE
	  AND problem.is_private = FALSE)
UNION ALL 
(SELECT problem.id AS problem_id, 
		1 AS homework,
		Language.name AS LANGUAGE
FROM problem_to_company
JOIN problem
ON problem_to_company.problem_id = problem.id
JOIN languagetoproblem 
ON languagetoproblem.pr_id = problem.id
JOIN Language 
ON Language.id = languagetoproblem.lang_id 
WHERE problem_to_company.company_id = 1
	  AND problem.is_visible = TRUE)
),
all_solved_task_lang AS
(SELECT DISTINCT user_id, problem_id, LANGUAGE
FROM codesubmit
JOIN tasks_corp USING(problem_id)
JOIN users_corp USING(user_id)
WHERE is_false = 0
)
SELECT  LANGUAGE, count(*)
FROM all_solved_task_lang
GROUP BY 1


-- решение по языкам динамика за период
WITH users_corp AS (
SELECT id AS user_id, username
FROM users 
WHERE company_id = 1 AND users.id > 93 
),
tasks_corp AS (
-- все задачи для клиента 1 с пометкой языка, домаш.задания
(SELECT	problem.id AS problem_id,
		0 AS homework,
		Language.name AS LANGUAGE
FROM problem
LEFT JOIN languagetoproblem 
ON languagetoproblem.pr_id = problem.id
JOIN Language 
ON Language.id = languagetoproblem.lang_id 
WHERE problem.is_visible = TRUE
	  AND problem.is_private = FALSE)
UNION ALL 
(SELECT problem.id AS problem_id, 
		1 AS homework,
		Language.name AS LANGUAGE
FROM problem_to_company
JOIN problem
ON problem_to_company.problem_id = problem.id
JOIN languagetoproblem 
ON languagetoproblem.pr_id = problem.id
JOIN Language 
ON Language.id = languagetoproblem.lang_id 
WHERE problem_to_company.company_id = 1
	  AND problem.is_visible = TRUE)
),
task_solved AS  (
SELECT DISTINCT created_at::DATE, user_id, problem_id, homework, language
FROM codesubmit 
JOIN tasks_corp USING(problem_id)
JOIN users_corp USING(user_id)
WHERE is_false = 0 
)
SELECT created_at, 
        count(CASE WHEN language = 'SQL' THEN 1 END) SQL_resolved,
        count(CASE WHEN language = 'Python' THEN 1 END) Python_resolved
FROM task_solved
GROUP BY 1


-- воронка детализация по задачам
WITH users_corp AS (
-- все ученики от компании
SELECT id AS user_id
FROM users
WHERE company_id =1 AND users.id > 93
),
tasks_corp AS (
-- все задачи для клиента 1 с пометкой языка, домаш.задания, сложности и рейтинга
(SELECT	p.id AS problem_id,
		0 AS homework,
		l.lang_id AS LANGUAGE,
		p.complexity,
		p.rating
FROM problem p
LEFT JOIN languagetoproblem l
ON	l.pr_id = p.id
WHERE	p.is_visible = TRUE
	    AND p.is_private = FALSE)
UNION ALL 
(SELECT p.id AS problem_id,
		1 AS homework,
		l.lang_id AS language,
		p.complexity,
		p.rating
FROM problem_to_company ptc
JOIN problem p 
ON ptc.problem_id = p.id
JOIN languagetoproblem l
ON l.pr_id = p.id
WHERE ptc.company_id = 1
	  AND p.is_visible = TRUE)
),
all_attempts AS (
SELECT  user_id,
		problem_id,
		created_at,
		2 AS is_false -- метка, чтобы отличить, что это не submit
FROM coderun 
UNION ALL 
SELECT  user_id,
		problem_id,
		created_at,
		is_false
FROM codesubmit
),		
all_users_attempts AS (
SELECT	user_id,
		problem_id,
		sum(CASE WHEN created_at <= t.first_solve AND created_at >= t.first_submit THEN 1 END) cnt_attemppt_with_run,
		sum(CASE WHEN created_at <= t.first_solve AND is_false<>2 THEN 1 END) cnt_attempt_to_first_solve, -- число submit приведщих к решению задачи
		count(*) all_attempt -- всего попыток
FROM (SELECT user_id,
			 problem_id,
		 	 created_at,
		 	 is_false,
		 	 min(CASE WHEN is_false <>2 THEN created_at END) OVER(PARTITION BY problem_id, user_id) first_submit,
			 min(CASE WHEN is_false = 0 THEN created_at END) OVER(PARTITION BY problem_id, user_id) first_solve
	  FROM all_attempts
	  ) t
GROUP BY user_id, problem_id
ORDER BY 2
)
SELECT  problem_id, 
        l.name "Язык",
		count(user_id) "Решавших",
		count(DISTINCT CASE WHEN cnt_attempt_to_first_solve IS NOT NULL THEN user_id END) "Решивших",
		round(avg(cnt_attemppt_with_run),2) "От первой неудачи до первого решения (сред)",
		round(avg(cnt_attempt_to_first_solve),2) "Сред.количество проверок",
		round(avg(all_attempt),2) "Сред.число попыток"
FROM all_users_attempts 
JOIN users_corp using(user_id)
JOIN languagetoproblem 
ON languagetoproblem.pr_id = all_users_attempts.problem_id
JOIN language l
ON l.id = languagetoproblem.lang_id
JOIN problem 
ON problem.id = all_users_attempts.problem_id
GROUP BY problem_id, l.name --,complexity
HAVING count(user_id) > 3
ORDER BY 6 DESC


-- воронка итог
WITH users_corp AS (
SELECT id AS user_id, username
FROM users 
WHERE company_id = 1 AND users.id > 93 
),
tasks_corp AS (
-- все задачи для клиента 1 с пометкой языка, домаш.задания, сложности и рейтинга
(SELECT	problem.id AS problem_id,
		0 AS homework,
		languagetoproblem.lang_id AS LANGUAGE
FROM problem 
LEFT JOIN languagetoproblem
ON	languagetoproblem.pr_id = problem.id
WHERE	problem.is_visible = TRUE AND problem.is_private = FALSE)
UNION ALL 
(SELECT problem.id AS problem_id,
		1 AS homework,
		languagetoproblem.lang_id AS language
FROM problem_to_company
JOIN problem 
ON problem_to_company.problem_id = problem.id
JOIN languagetoproblem
ON languagetoproblem.pr_id = problem.id
WHERE problem_to_company.company_id = 1 AND problem.is_visible = TRUE)
),
users_tasks_corp AS (
SELECT  user_id,
		tasks_corp.*
FROM users_corp
CROSS JOIN tasks_corp  
),
all_users_attempts AS (
SELECT	user_id,
		problem_id,
		sum(CASE WHEN created_at <= t.first_solve THEN 1 END) cnt_attempt_to_first_solve, -- число попыток приведщих к решению задачи
		count(*) all_attempt -- всего попыток
FROM (SELECT user_id,
			 problem_id,
		 	 created_at,
		 	 is_false,
			 min(CASE WHEN is_false = 0 THEN created_at END) OVER(PARTITION BY problem_id, user_id) first_solve
	  FROM codesubmit
	  ) t
GROUP BY user_id, problem_id
ORDER BY 2
),
ditail_list_user_task AS (
-- студенты комп1 сколько решал задач с разбивкой по языкам и домашняя\общая, средняя попытка на задачу (до первого решения)
-- сколько решил, сколько не решил, сколько не пропустил (не было попыток. а учитывать ли тут run. возможно стоит отдельно сделать запрос)
SELECT  users_tasks_corp.user_id,
		language,
		homework,
		count(*) all_tasks, -- всего доступно задач по данному языку и типу(дом./общая)
		count(all_users_attempts.problem_id) try_solve_diff_tasks, -- кол-во различных задач которые пытался решить студент
		avg(cnt_attempt_to_first_solve) avg_attempts, --ср.число попыток на решение одной задачи
		count(cnt_attempt_to_first_solve) diff_solved -- всего успешно решенных задач
FROM users_tasks_corp 
LEFT JOIN all_users_attempts 
ON users_tasks_corp.user_id = all_users_attempts.user_id AND users_tasks_corp.problem_id = all_users_attempts.problem_id
GROUP BY users_tasks_corp.user_id, language, homework
--HAVING	utc."language" = 3
ORDER BY 1
),
detail_users_solved AS (
-- разбивка по студентам, и отношение решенных задач к общему количеству в домашках и общих задачах
SELECT  user_id,
		sum(CASE WHEN homework = 0 THEN all_tasks end) total_dop,
		sum(CASE WHEN homework = 0 THEN diff_solved end) solved_dop,
		sum(CASE WHEN homework = 1 THEN all_tasks end) total_home,
		sum(CASE WHEN homework = 1 THEN diff_solved end) solved_home,
		round(sum(CASE WHEN homework = 1 THEN diff_solved end)/sum(CASE WHEN homework = 1 THEN all_tasks end),2) per
FROM ditail_list_user_task
GROUP BY user_id
HAVING sum(diff_solved )>0 
ORDER BY per desc
),
all_attempts AS ( 
 SELECT user_id, created_at, problem_id 
 FROM coderun 
 WHERE user_id IN (SELECT user_id FROM users_corp) 
UNION ALL 
 SELECT user_id, created_at, problem_id 
 FROM codesubmit 
 WHERE user_id IN (SELECT user_id FROM users_corp) 
),
users_corp_entry as (
-- пользователи, которые заходили на платформу хотя бы один раз.   123
SELECT count(DISTINCT user_id) exists_one_entry
FROM userentry 
WHERE user_id IN (SELECT user_id FROM users_corp) 
ORDER BY 1
),
-- делали хотя бы одну попытку 96
exist_attempt as (
SELECT count(DISTINCT user_id) exist_one_attempt 
FROM  users_corp
JOIN all_attempts a USING(user_id)
),
exists_submit as (
-- отправляли хотя бы один раз код на проверку и решили хотя бы одну задачу  95/95
SELECT count(DISTINCT user_id) exists_one_submit  
FROM codesubmit
WHERE user_id IN (SELECT user_id FROM users_corp) 
),
exists_solution as (
-- решили хотя бы одну задачу  95/95
SELECT 	count(DISTINCT CASE WHEN is_false=0 THEN user_id END) exist_one_solve
FROM codesubmit 
WHERE user_id IN (SELECT user_id FROM users_corp) 
)
SELECT count(*) total,	'Всех студентов' AS action
FROM users_corp
UNION ALL 
SELECT	exists_one_entry total,	'Зашли на платформу' AS action
FROM users_corp_entry
UNION ALL
SELECT exist_one_attempt total, 'Сделали попытку' AS action
FROM exist_attempt
UNION ALL 
SELECT exists_one_submit total, 'Отправили на проверку' AS action
FROM 	exists_submit
UNION ALL 
SELECT exist_one_solve total, 'Решили задачу' AS action
FROM exists_solution
UNION ALL 
SELECT count(CASE WHEN per>0.5 THEN user_id END) total,	'Решили > 50% домашки' AS action
FROM detail_users_solved
UNION ALL 
SELECT count(CASE WHEN per>0.75 THEN user_id END) total, 'Решили > 75% домашки' AS action
FROM detail_users_solved
UNION ALL 
SELECT count(CASE WHEN per>0.95 THEN user_id END) total, 'Решили > 95% домашки' AS action
FROM detail_users_solved
