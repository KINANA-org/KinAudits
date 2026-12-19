






-- =============================================
-- Author:		<Author,,Name>
-- Create date: <Create Date,,>
-- Description:	<Description,,>
-- =============================================
CREATE PROCEDURE [dbo].[BE_Employee_SearchNoRoles]

@employeeName nvarchar(255) = null,
@isActive bit = 1

AS
BEGIN
	SET NOCOUNT ON;

	
SELECT        employees.employeeId, ISNULL(employees.supervisorId,'')'supervisorId', employees.employeeName, employees.idNo, employees.userSecId, employees.address, employees.mobileNo1, employees.mobileNo2, employees.company, 
                         employees.jobTitle, employees.qualification, employees.hiringDate, employees.isActive, employees.remarks, AspNetUsers.UserName
FROM            employees INNER JOIN
                         AspNetUsers ON employees.userSecId = AspNetUsers.Id
	where( @employeeName is null or employeeName like '%' + @employeeName + '%')
	AND employees.isActive =@isActive
	

	


END

GO

