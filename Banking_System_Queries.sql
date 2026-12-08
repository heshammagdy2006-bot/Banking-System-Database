-- Q1: Produce an account statement for one account in a date range
-- with the transaction type, amount, channel, and branch.

SELECT
    T.Transaction_ID,
    T.Transaction_Date_Time,
    T.Transaction_Type,
    T.Amount,
    T.Channel,
    B.Branch_Name
FROM `Transaction` T
JOIN Transaction_Entry TE
    ON T.Transaction_ID = TE.Transaction_ID
JOIN Account A
    ON TE.Account_ID = A.Account_ID
JOIN Branch B
    ON A.Branch_ID = B.Branch_ID
WHERE A.Account_ID = 1
AND T.Transaction_Date_Time >= '2020-01-01'
AND T.Transaction_Date_Time < '2021-01-01'
ORDER BY T.Transaction_Date_Time;
-- Q2: Show each customer with all of their accounts,
-- account types, and cards.

SELECT
    C.Customer_ID,
    C.Customer_Type,
    A.Account_ID,
    A.Account_Number,
    AT.Type_Name,
    CD.Card_Number,
    CD.Card_Status

FROM Customer C

LEFT JOIN Account_Holder AH
    ON C.Customer_ID = AH.Customer_ID

LEFT JOIN Account A
    ON AH.Account_ID = A.Account_ID

LEFT JOIN Account_Type AT
    ON A.Type_ID = AT.Type_ID

LEFT JOIN Card CD
    ON A.Account_ID = CD.Account_ID;
-- Q3: List the customers who have no active account.

SELECT
    C.Customer_ID,
    C.Customer_Type,
    C.Risk_Level

FROM Customer C

WHERE NOT EXISTS (
    SELECT *
    FROM Account_Holder AH
    JOIN Account A
        ON AH.Account_ID = A.Account_ID
    WHERE AH.Customer_ID = C.Customer_ID
    AND A.Account_Status = 'Active'
);
-- Q4: Calculate the total deposits and total withdrawals
-- of each branch for each month.

SELECT
    B.Branch_ID,
    B.Branch_Name,
    YEAR(T.Transaction_Date_Time) AS Year,
    MONTH(T.Transaction_Date_Time) AS Month,

    SUM(CASE
        WHEN T.Transaction_Type = 'Deposit'
        THEN TE.Amount
        ELSE 0
    END) AS Total_Deposits,

    SUM(CASE
        WHEN T.Transaction_Type = 'Withdrawal'
        THEN TE.Amount
        ELSE 0
    END) AS Total_Withdrawals

FROM Branch B

JOIN Account A
    ON B.Branch_ID = A.Branch_ID

JOIN Transaction_Entry TE
    ON A.Account_ID = TE.Account_ID

JOIN `Transaction` T
    ON TE.Transaction_ID = T.Transaction_ID

GROUP BY
    B.Branch_ID,
    B.Branch_Name,
    YEAR(T.Transaction_Date_Time),
    MONTH(T.Transaction_Date_Time)

ORDER BY Year, Month;
-- Q5: List the accounts that made more than 20 transactions
-- in the last month, with the number and total amount
-- of their transactions.

SELECT
    A.Account_ID,
    A.Account_Number,

    COUNT(DISTINCT T.Transaction_ID) AS Total_Transactions,

    SUM(TE.Amount) AS Total_Amount

FROM Account A

JOIN Transaction_Entry TE
    ON A.Account_ID = TE.Account_ID

JOIN `Transaction` T
    ON TE.Transaction_ID = T.Transaction_ID

WHERE T.Transaction_Date_Time >=
    DATE_FORMAT(CURDATE() - INTERVAL 1 MONTH, '%Y-%m-01')

AND T.Transaction_Date_Time <
    DATE_FORMAT(CURDATE(), '%Y-%m-01')

GROUP BY
    A.Account_ID,
    A.Account_Number

HAVING COUNT(DISTINCT T.Transaction_ID) > 20;
-- Q6: Create a function that returns the current balance
-- of an account calculated from its debit and credit entries.

DELIMITER //

CREATE FUNCTION Get_Account_Balance(p_Account_ID INT)

RETURNS DECIMAL(12,2)

READS SQL DATA

BEGIN

    DECLARE Current_Balance DECIMAL(12,2);

    SELECT COALESCE(
        SUM(
            CASE
                WHEN Entry_Type = 'Credit' THEN Amount
                WHEN Entry_Type = 'Debit' THEN -Amount
                ELSE 0
            END
        ), 0
    )

    INTO Current_Balance

    FROM Transaction_Entry

    WHERE Account_ID = p_Account_ID;

    RETURN Current_Balance;

END //

DELIMITER ;

-- Example:
SELECT Get_Account_Balance(1);
-- Q7: Create a procedure that transfers money between
-- two accounts inside one transaction, checking balance
-- and status, with COMMIT on success and ROLLBACK on error.

DELIMITER //

CREATE PROCEDURE Transfer_Money(
    IN p_From_Account INT,
    IN p_To_Account INT,
    IN p_Amount DECIMAL(12,2)
)

BEGIN

    DECLARE v_Balance DECIMAL(12,2);
    DECLARE v_Status VARCHAR(20);
    DECLARE v_To_Status VARCHAR(20);
    DECLARE v_Transaction_ID INT;
    DECLARE v_Entry_ID INT;

    DECLARE EXIT HANDLER FOR SQLEXCEPTION
    BEGIN
        ROLLBACK;
        RESIGNAL;
    END;

    START TRANSACTION;

    IF p_Amount <= 0 OR p_From_Account = p_To_Account THEN
        SIGNAL SQLSTATE '45000'
        SET MESSAGE_TEXT = 'Invalid transfer amount or accounts';
    END IF;

    SELECT COUNT(*) INTO @Account_Count
    FROM Account
    WHERE Account_ID IN (p_From_Account, p_To_Account);

    IF @Account_Count <> 2 THEN
        SIGNAL SQLSTATE '45000'
        SET MESSAGE_TEXT = 'Account not found';
    END IF;

    SELECT Balance, Account_Status
    INTO v_Balance, v_Status
    FROM Account
    WHERE Account_ID = p_From_Account
    FOR UPDATE;

    SELECT Account_Status
    INTO v_To_Status
    FROM Account
    WHERE Account_ID = p_To_Account
    FOR UPDATE;

    IF v_Status <> 'Active' OR v_To_Status <> 'Active' THEN
        SIGNAL SQLSTATE '45000'
        SET MESSAGE_TEXT = 'Account is not active';
    END IF;

    IF v_Balance < p_Amount THEN
        SIGNAL SQLSTATE '45000'
        SET MESSAGE_TEXT = 'Insufficient balance';
    END IF;

    UPDATE Account
    SET Balance = Balance - p_Amount
    WHERE Account_ID = p_From_Account;

    UPDATE Account
    SET Balance = Balance + p_Amount
    WHERE Account_ID = p_To_Account;

    SELECT COALESCE(MAX(Transaction_ID), 0) + 1
    INTO v_Transaction_ID
    FROM `Transaction`;

    INSERT INTO `Transaction` (
        Transaction_ID,
        Transaction_Date_Time,
        Transaction_Type,
        Amount,
        Channel,
        Reference_Number,
        Transaction_Status
    )
    VALUES (
        v_Transaction_ID,
        NOW(),
        'Transfer',
        p_Amount,
        'Mobile App',
        CONCAT('TRF-', v_Transaction_ID),
        'Completed'
    );

    SELECT COALESCE(MAX(Entry_ID), 0) + 1
    INTO v_Entry_ID
    FROM Transaction_Entry;

    INSERT INTO Transaction_Entry
    VALUES (
        v_Entry_ID,
        v_Transaction_ID,
        p_From_Account,
        'Debit',
        p_Amount
    );

    INSERT INTO Transaction_Entry
    VALUES (
        v_Entry_ID + 1,
        v_Transaction_ID,
        p_To_Account,
        'Credit',
        p_Amount
    );

    COMMIT;

END //

DELIMITER ;

-- Example:
CALL Transfer_Money(1, 2, 500);
-- Q8: Create a procedure that pays the next unpaid
-- installment of a loan and marks it as paid.

DELIMITER //

CREATE PROCEDURE Pay_Installment(
    IN p_Loan_ID INT,
    IN p_Transaction_ID INT
)

BEGIN

    DECLARE v_Installment_Number INT;
    DECLARE v_Installment_Count INT;
    DECLARE v_Transaction_Count INT;

    DECLARE EXIT HANDLER FOR SQLEXCEPTION
    BEGIN
        ROLLBACK;
        RESIGNAL;
    END;

    START TRANSACTION;

    SELECT COUNT(*) INTO v_Transaction_Count
    FROM `Transaction`
    WHERE Transaction_ID = p_Transaction_ID;

    IF v_Transaction_Count = 0 THEN
        SIGNAL SQLSTATE '45000'
        SET MESSAGE_TEXT = 'Transaction not found';
    END IF;

    SELECT COUNT(*) INTO v_Installment_Count
    FROM Installment
    WHERE Loan_ID = p_Loan_ID
    AND Paid_Date IS NULL;

    IF v_Installment_Count = 0 THEN
        SIGNAL SQLSTATE '45000'
        SET MESSAGE_TEXT = 'No unpaid installment found';
    END IF;

    SELECT Installment_Number
    INTO v_Installment_Number
    FROM Installment
    WHERE Loan_ID = p_Loan_ID
    AND Paid_Date IS NULL
    ORDER BY Installment_Number
    LIMIT 1
    FOR UPDATE;

    UPDATE Installment

    SET Paid_Date = CURDATE(),
        Transaction_ID = p_Transaction_ID

    WHERE Loan_ID = p_Loan_ID
    AND Installment_Number = v_Installment_Number;

    COMMIT;

END //

DELIMITER ;

-- Example:
CALL Pay_Installment(1, 1);
-- Q9: Create a trigger that writes an audit record
-- (old value, new value, and time) whenever an
-- account's balance or status changes.

DELIMITER //

CREATE TRIGGER Account_Audit_Trigger

AFTER UPDATE ON Account

FOR EACH ROW

BEGIN

    IF OLD.Balance <> NEW.Balance THEN

        INSERT INTO Account_Audit_Log (
            Log_ID,
            Account_ID,
            Changed_Field,
            Old_Value,
            New_Value,
            Changed_By,
            Changed_At
        )

        VALUES (
            (SELECT COALESCE(MAX(Log_ID), 0) + 1
             FROM Account_Audit_Log),
            NEW.Account_ID,
            'Balance',
            OLD.Balance,
            NEW.Balance,
            NULL,
            NOW()
        );

    END IF;

    IF OLD.Account_Status <> NEW.Account_Status THEN

        INSERT INTO Account_Audit_Log (
            Log_ID,
            Account_ID,
            Changed_Field,
            Old_Value,
            New_Value,
            Changed_By,
            Changed_At
        )

        VALUES (
            (SELECT COALESCE(MAX(Log_ID), 0) + 1
             FROM Account_Audit_Log),
            NEW.Account_ID,
            'Status',
            OLD.Account_Status,
            NEW.Account_Status,
            NULL,
            NOW()
        );

    END IF;

END //

DELIMITER ;

-- Example:
UPDATE Account
SET Balance = Balance + 500
WHERE Account_ID = 1;

-- Check result:
SELECT * FROM Account_Audit_Log;
-- Q10: Create a trigger that inserts a fraud alert
-- when an account makes more than 5 transactions
-- within 10 minutes or a single amount above a limit.

DELIMITER //

CREATE TRIGGER Fraud_Detection_Trigger

AFTER INSERT ON Transaction_Entry

FOR EACH ROW

BEGIN

    DECLARE v_Count INT;
    DECLARE v_Amount DECIMAL(12,2);
    DECLARE v_Date DATETIME;
    DECLARE v_Alert_ID INT;
    DECLARE v_Reason VARCHAR(255);

    SELECT
        Transaction_Date_Time,
        Amount
    INTO
        v_Date,
        v_Amount
    FROM `Transaction`
    WHERE Transaction_ID = NEW.Transaction_ID;

    SELECT COUNT(*)
    INTO v_Count

    FROM Transaction_Entry TE

    JOIN `Transaction` T
        ON TE.Transaction_ID = T.Transaction_ID

    WHERE TE.Account_ID = NEW.Account_ID

    AND T.Transaction_Date_Time
        BETWEEN DATE_SUB(v_Date, INTERVAL 10 MINUTE)
        AND v_Date;

    IF v_Count > 5 OR v_Amount > 50000 THEN

        IF v_Count > 5 AND v_Amount > 50000 THEN
            SET v_Reason = 'Too many transactions and high amount';

        ELSEIF v_Count > 5 THEN
            SET v_Reason = 'More than 5 transactions in 10 minutes';

        ELSE
            SET v_Reason = 'Transaction amount above 50000';
        END IF;

        SELECT COALESCE(MAX(Alert_ID), 0) + 1
        INTO v_Alert_ID
        FROM Fraud_Alert;

        INSERT INTO Fraud_Alert (
            Alert_ID,
            Transaction_ID,
            Alert_Date,
            Reason,
            Reviewer_ID
        )

        VALUES (
            v_Alert_ID,
            NEW.Transaction_ID,
            NOW(),
            v_Reason,
            NULL
        );

    END IF;

END //

DELIMITER ;

-- Check result:
SELECT * FROM Fraud_Alert;