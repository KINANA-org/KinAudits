






-- =============================================
-- Author:		<Author,,Name>
-- Create date: <Create Date,,>
-- Description:	<Description,,>
-- =============================================
Create PROCEDURE [dbo].[BE_Industry_SelectByID]

@indusrtryId bigint

AS
BEGIN
	SET NOCOUNT ON;
	
	SELECT * FROM industries where industryId=@indusrtryId

END

GO

