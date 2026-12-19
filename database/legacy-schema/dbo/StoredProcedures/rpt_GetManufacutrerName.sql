


-- =============================================
-- Author:		<Author,,Name>
-- Create date: <Create Date,,>
-- Description:	<Description,,>
-- =============================================
CREATE PROCEDURE [dbo].[rpt_GetManufacutrerName]
@manufacturerID			Varchar(MAX)
AS
BEGIN
Select manufacturers.manufacturerNameEN,manufacturers.manufacturerId
from manufacturers Where manufacturerId IN (Select Value from rpt_FnSplit(@manufacturerID))
END

GO

