






-- =============================================
-- Author:		<Author,,Name>
-- Create date: <Create Date,,>
-- Description:	<Description,,>
-- =============================================
Create PROCEDURE [dbo].[BE_Employee_SearchAllNoRoles]

@employeeName nvarchar(255) = null

AS
BEGIN
	SET NOCOUNT ON;

	
SELECT        employees.employeeId, ISNULL(employees.supervisorId,'')'supervisorId', employees.employeeName, employees.idNo, employees.userSecId, employees.address, employees.mobileNo1, employees.mobileNo2, employees.company, 
                         employees.jobTitle, employees.qualification, employees.hiringDate, employees.isActive, employees.remarks, AspNetUsers.UserName
FROM            employees INNER JOIN
                         AspNetUsers ON employees.userSecId = AspNetUsers.Id
	where( @employeeName is null or employeeName like '%' + @employeeName + '%')
	
	

	


END

GO

