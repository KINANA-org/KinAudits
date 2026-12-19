






-- =============================================
-- Author:		<Author,,Name>
-- Create date: <Create Date,,>
-- Description:	<Description,,>
-- =============================================
CREATE PROCEDURE [dbo].[BE_Employee_SearchByRole]


@Role bigint = -1,
@isActive bit = 1

AS
BEGIN
	SET NOCOUNT ON;
	
	SELECT        employees.employeeId, ISNULL(employees.supervisorId,'')'supervisorId', employees.employeeName, employees.idNo, employees.userSecId, employees.address, employees.mobileNo1, employees.mobileNo2, employees.company, 
                         employees.jobTitle, employees.qualification, employees.hiringDate, employees.isActive, employees.remarks, AspNetUserRoles.RoleId
FROM            employees INNER JOIN
                         AspNetUserRoles ON employees.userSecId = AspNetUserRoles.UserId

	where( AspNetUserRoles.RoleId =-1 or AspNetUserRoles.RoleId = @Role )
	AND employees.isActive =@isActive

END

GO

