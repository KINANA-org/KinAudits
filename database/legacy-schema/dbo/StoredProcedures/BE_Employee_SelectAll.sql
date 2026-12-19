






CREATE PROCEDURE [dbo].[BE_Employee_SelectAll]
AS
	SET NOCOUNT ON;
SELECT         employees.employeeId, ISNULL(employees.supervisorId,'')'supervisorId', employees.employeeName, employees.idNo, employees.userSecId, employees.address, employees.mobileNo1, employees.mobileNo2, employees.company, 
                         employees.jobTitle, employees.qualification, employees.hiringDate, employees.isActive, employees.remarks

FROM            employees

GO

