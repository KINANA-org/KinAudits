






-- =============================================
-- Author:		<Author,,Name>
-- Create date: <Create Date,,>
-- Description:	<Description,,>
-- =============================================
CREATE PROCEDURE [dbo].[BE_Employee_SelectByID]

@employeeId bigint

AS
BEGIN
	SET NOCOUNT ON;
	
	SELECT        employees.employeeId, ISNULL(employees.supervisorId,'')'supervisorId', employees.employeeName, employees.idNo, employees.userSecId, employees.address, employees.mobileNo1, employees.mobileNo2, employees.company, 
                         employees.jobTitle, employees.qualification, employees.hiringDate, employees.isActive, employees.remarks, AspNetUsers.UserName
FROM            employees INNER JOIN
                         AspNetUsers ON employees.userSecId = AspNetUsers.Id
WHERE        (employees.employeeId = @employeeId)

END

GO

