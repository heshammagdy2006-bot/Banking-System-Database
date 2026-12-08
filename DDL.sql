CREATE DATABASE Banking_System;

USE Banking_System;
CREATE TABLE Branch (
    Branch_ID INT PRIMARY KEY,
    Branch_Name VARCHAR(100),
    Street VARCHAR(100),
    City VARCHAR(50),
    State VARCHAR(50),
    Postal_Code VARCHAR(20),
    Country VARCHAR(50),
    Manager_ID INT UNIQUE
);

CREATE TABLE Employee (
    Employee_ID INT PRIMARY KEY,
    First_Name VARCHAR(50),
    Middle_Name VARCHAR(50),
    Last_Name VARCHAR(50),
    Job_Title VARCHAR(50),
    Salary DECIMAL(10,2),
    Hire_Date DATE,
    Branch_ID INT,
    Supervisor_ID INT,

    FOREIGN KEY (Branch_ID) REFERENCES Branch(Branch_ID),
    FOREIGN KEY (Supervisor_ID) REFERENCES Employee(Employee_ID)
);

ALTER TABLE Branch
ADD FOREIGN KEY (Manager_ID) REFERENCES Employee(Employee_ID);


CREATE TABLE Branch_Phone (
    Branch_ID INT,
    Phone VARCHAR(20),

    PRIMARY KEY (Branch_ID, Phone),

    FOREIGN KEY (Branch_ID) REFERENCES Branch(Branch_ID)
);
CREATE TABLE Account_Type (
    Type_ID INT PRIMARY KEY,
    Type_Name ENUM('Current', 'Savings', 'Deposit'),
    Minimum_Balance DECIMAL(12,2),
    Daily_Withdrawal_Limit DECIMAL(12,2),
    Interest_Rate DECIMAL(5,2)
);
CREATE TABLE Account (
    Account_ID INT PRIMARY KEY,
    Account_Number VARCHAR(30) UNIQUE,
    Open_Date DATE,
    Balance DECIMAL(12,2),
    Account_Status ENUM('Active', 'Frozen', 'Closed'),
    Branch_ID INT,
    Type_ID INT,

    FOREIGN KEY (Branch_ID) REFERENCES Branch(Branch_ID),
    FOREIGN KEY (Type_ID) REFERENCES Account_Type(Type_ID)
);
CREATE TABLE Customer (
    Customer_ID INT PRIMARY KEY,
    Customer_Type ENUM('Individual', 'Company'),
    Risk_Level VARCHAR(30)
);
CREATE TABLE Individual_Customer (
    Customer_ID INT PRIMARY KEY,
    National_ID VARCHAR(30) UNIQUE,
    Full_Name VARCHAR(100),
    Date_Of_Birth DATE,

    FOREIGN KEY (Customer_ID) REFERENCES Customer(Customer_ID)
);
CREATE TABLE Company_Customer (
    Customer_ID INT PRIMARY KEY,
    Commercial_Registration VARCHAR(50) UNIQUE,
    Company_Name VARCHAR(100),

    FOREIGN KEY (Customer_ID) REFERENCES Customer(Customer_ID)
);
CREATE TABLE Customer_Email (
    Customer_ID INT,
    Email VARCHAR(100),

    PRIMARY KEY (Customer_ID, Email),

    FOREIGN KEY (Customer_ID) REFERENCES Customer(Customer_ID)
);

CREATE TABLE Customer_Phone (
    Customer_ID INT,
    Phone VARCHAR(20),

    PRIMARY KEY (Customer_ID, Phone),

    FOREIGN KEY (Customer_ID) REFERENCES Customer(Customer_ID)
);
CREATE TABLE Customer_Address (
    Address_ID INT PRIMARY KEY,
    Customer_ID INT,
    Street VARCHAR(100),
    City VARCHAR(50),
    State VARCHAR(50),
    Postal_Code VARCHAR(20),
    Country VARCHAR(50),

    FOREIGN KEY (Customer_ID) REFERENCES Customer(Customer_ID)
);
CREATE TABLE Beneficiary (
    Beneficiary_ID INT PRIMARY KEY,
    Customer_ID INT,
    Beneficiary_Name VARCHAR(100),
    Bank_Name VARCHAR(100),
    Account_Number VARCHAR(30),

    FOREIGN KEY (Customer_ID)
    REFERENCES Individual_Customer(Customer_ID)
);
CREATE TABLE Account_Holder (
    Account_ID INT,
    Customer_ID INT,
    Holder_Role ENUM('Primary', 'Joint'),

    PRIMARY KEY (Account_ID, Customer_ID),

    FOREIGN KEY (Account_ID) REFERENCES Account(Account_ID),
    FOREIGN KEY (Customer_ID) REFERENCES Customer(Customer_ID)
);
CREATE TABLE `Transaction` (
    Transaction_ID INT PRIMARY KEY,
    Transaction_Date_Time DATETIME,
    Transaction_Type ENUM(
        'Deposit',
        'Withdrawal',
        'Transfer',
        'Installment Payment'
    ),
    Amount DECIMAL(12,2),
    Channel ENUM('Branch', 'ATM', 'Mobile App'),
    Reference_Number VARCHAR(50) UNIQUE,
    Transaction_Status VARCHAR(30),
    Reverses_Transaction_ID INT,

    FOREIGN KEY (Reverses_Transaction_ID)
    REFERENCES `Transaction`(Transaction_ID)
);
CREATE TABLE Transaction_Entry (
    Entry_ID INT PRIMARY KEY,
    Transaction_ID INT,
    Account_ID INT,
    Entry_Type ENUM('Debit', 'Credit'),
    Amount DECIMAL(12,2),

    FOREIGN KEY (Transaction_ID)
    REFERENCES `Transaction`(Transaction_ID),

    FOREIGN KEY (Account_ID)
    REFERENCES Account(Account_ID)
);
CREATE TABLE Account_Audit_Log (
    Log_ID INT PRIMARY KEY,
    Account_ID INT,
    Changed_Field ENUM('Balance', 'Status'),
    Old_Value VARCHAR(100),
    New_Value VARCHAR(100),
    Changed_By INT,
    Changed_At DATETIME,

    FOREIGN KEY (Account_ID) REFERENCES Account(Account_ID),
    FOREIGN KEY (Changed_By) REFERENCES Employee(Employee_ID)
);
CREATE TABLE Fraud_Alert (
    Alert_ID INT PRIMARY KEY,
    Transaction_ID INT,
    Alert_Date DATETIME,
    Reason VARCHAR(255),
    Reviewer_ID INT,

    FOREIGN KEY (Transaction_ID)
    REFERENCES `Transaction`(Transaction_ID),

    FOREIGN KEY (Reviewer_ID)
    REFERENCES Employee(Employee_ID)
);
CREATE TABLE Loan_Application (
    Application_ID INT PRIMARY KEY,
    Customer_ID INT,
    Requested_Amount DECIMAL(12,2),
    Application_Date DATE,
    Decision ENUM('Pending', 'Approved', 'Rejected'),

    FOREIGN KEY (Customer_ID) REFERENCES Customer(Customer_ID)
);
CREATE TABLE Loan (
    Loan_ID INT PRIMARY KEY,
    Application_ID INT UNIQUE,
    Principal DECIMAL(12,2),
    Interest_Rate DECIMAL(5,2),
    Term_Months INT,
    Loan_Status VARCHAR(30),
    Officer_ID INT,

    FOREIGN KEY (Application_ID)
    REFERENCES Loan_Application(Application_ID),

    FOREIGN KEY (Officer_ID)
    REFERENCES Employee(Employee_ID)
);
CREATE TABLE Installment (
    Loan_ID INT,
    Installment_Number INT,
    Due_Date DATE,
    Amount DECIMAL(12,2),
    Paid_Date DATE,
    Transaction_ID INT,

    PRIMARY KEY (Loan_ID, Installment_Number),

    FOREIGN KEY (Loan_ID) REFERENCES Loan(Loan_ID),

    FOREIGN KEY (Transaction_ID)
    REFERENCES `Transaction`(Transaction_ID)
);
CREATE TABLE Card (
    Card_ID INT PRIMARY KEY,
    Card_Number VARCHAR(30) UNIQUE,
    Expiry_Date DATE,
    Daily_Limit DECIMAL(12,2),
    Card_Status VARCHAR(30),
    Account_ID INT NOT NULL,

    FOREIGN KEY (Account_ID) REFERENCES Account(Account_ID)
);